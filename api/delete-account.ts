import type { VercelRequest, VercelResponse } from '@vercel/node';
import { createClient, type SupabaseClient } from '@supabase/supabase-js';

// Exclusão de conta exigida pela App Store (Guideline 5.1.1(v)).
// Apaga o usuário do Supabase Auth e, se ele for o único membro da empresa,
// todos os dados e arquivos da empresa.

const SUPABASE_URL = process.env.SUPABASE_URL || 'https://dzazwpgjncowkudkdhca.supabase.co';
const SERVICE_ROLE = process.env.SUPABASE_SERVICE_ROLE_KEY || '';

// Tabelas com company_id. Filhas antes das mães.
const COMPANY_TABLES = [
  'receipt_payment_schedules',
  'receipts',
  'clients',
  'service_catalog',
  'expense_receipts',
  'expenses_v2',
  'entries_v2',
  'expense_categories',
  'entry_categories',
  'vendor_category_map',
  'monthly_fiscal_snapshots',
  'business_vehicles',
  'report_exports',
  'app_settings',
];

const STORAGE_BUCKETS = ['receipts', 'system_backups'];

function setCors(res: VercelResponse) {
  res.setHeader('Access-Control-Allow-Origin', '*');
  res.setHeader('Access-Control-Allow-Methods', 'POST, OPTIONS');
  res.setHeader('Access-Control-Allow-Headers', 'Authorization, Content-Type');
}

async function removeFolder(admin: SupabaseClient, bucket: string, prefix: string) {
  // list() pagina em 100; apaga em lotes até esvaziar.
  for (;;) {
    const { data, error } = await admin.storage.from(bucket).list(prefix, { limit: 100 });
    if (error) {
      if (/not found/i.test(error.message)) return;
      throw new Error(`storage list ${bucket}: ${error.message}`);
    }
    const files = (data || []).filter((f) => f.id !== null).map((f) => `${prefix}/${f.name}`);
    if (files.length === 0) return;
    const { error: rmError } = await admin.storage.from(bucket).remove(files);
    if (rmError) throw new Error(`storage remove ${bucket}: ${rmError.message}`);
  }
}

export default async function handler(req: VercelRequest, res: VercelResponse) {
  setCors(res);
  if (req.method === 'OPTIONS') return res.status(204).end();
  if (req.method !== 'POST') return res.status(405).json({ error: 'method_not_allowed' });
  if (!SERVICE_ROLE) return res.status(500).json({ error: 'server_not_configured' });

  const token = (req.headers.authorization || '').replace(/^Bearer\s+/i, '').trim();
  if (!token) return res.status(401).json({ error: 'unauthorized' });

  const admin = createClient(SUPABASE_URL, SERVICE_ROLE, {
    auth: { autoRefreshToken: false, persistSession: false },
  });

  const { data: userData, error: userError } = await admin.auth.getUser(token);
  const user = userData?.user;
  if (userError || !user) return res.status(401).json({ error: 'unauthorized' });

  try {
    const { data: profile } = await admin
      .from('profiles')
      .select('company_id')
      .eq('id', user.id)
      .maybeSingle();

    const companyId: string | null = profile?.company_id ?? null;

    if (companyId) {
      const { count } = await admin
        .from('profiles')
        .select('id', { count: 'exact', head: true })
        .eq('company_id', companyId)
        .neq('id', user.id);

      // Só apaga os dados da empresa se ninguém mais faz parte dela.
      if (!count) {
        for (const bucket of STORAGE_BUCKETS) {
          await removeFolder(admin, bucket, companyId);
        }
        for (const table of COMPANY_TABLES) {
          const { error } = await admin.from(table).delete().eq('company_id', companyId);
          // Ignora tabela inexistente (42P01); qualquer outro erro interrompe.
          if (error && error.code !== '42P01') throw new Error(`${table}: ${error.message}`);
        }
        const { error: companyError } = await admin.from('companies').delete().eq('id', companyId);
        if (companyError) throw new Error(`companies: ${companyError.message}`);
      }
    }

    const { error: profileError } = await admin.from('profiles').delete().eq('id', user.id);
    if (profileError) throw new Error(`profiles: ${profileError.message}`);

    const { error: deleteError } = await admin.auth.admin.deleteUser(user.id);
    if (deleteError) throw new Error(`auth: ${deleteError.message}`);

    return res.status(200).json({ ok: true });
  } catch (e: any) {
    console.error('delete-account failed', user.id, e?.message);
    return res.status(500).json({ error: 'delete_failed' });
  }
}
