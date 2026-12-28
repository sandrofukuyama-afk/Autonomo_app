import type { VercelRequest, VercelResponse } from '@vercel/node';
import { createClient } from '@supabase/supabase-js';

// Backend da área do admin. Toda chamada exige o token de um usuário com
// profiles.role = 'admin'; a tela do app não é a barreira de segurança.

const SUPABASE_URL = process.env.SUPABASE_URL || 'https://dzazwpgjncowkudkdhca.supabase.co';
const SERVICE_ROLE = process.env.SUPABASE_SERVICE_ROLE_KEY || '';

const PAGE_SIZE = 50;
const BLOCK_DURATION = '876000h'; // ~100 anos
const UUID = /^[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}$/i;

function setCors(res: VercelResponse) {
  res.setHeader('Access-Control-Allow-Origin', '*');
  res.setHeader('Access-Control-Allow-Methods', 'POST, OPTIONS');
  res.setHeader('Access-Control-Allow-Headers', 'Authorization, Content-Type');
  res.setHeader('Cache-Control', 'no-store');
}

export default async function handler(req: VercelRequest, res: VercelResponse) {
  setCors(res);
  if (req.method === 'OPTIONS') return res.status(204).end();
  if (req.method !== 'POST') return res.status(405).json({ error: 'method_not_allowed' });
  if (!SERVICE_ROLE) return res.status(500).json({ error: 'server_not_configured' });

  const token = (req.headers.authorization || '').replace(/^Bearer\s+/i, '').trim();
  if (!token) return res.status(401).json({ error: 'unauthorized' });

  const db = createClient(SUPABASE_URL, SERVICE_ROLE, {
    auth: { autoRefreshToken: false, persistSession: false },
  });

  try {
    const { data: userData, error: userError } = await db.auth.getUser(token);
    const caller = userData?.user;
    if (userError || !caller) return res.status(401).json({ error: 'unauthorized' });

    const { data: profile, error: profileError } = await db
      .from('profiles')
      .select('role')
      .eq('id', caller.id)
      .maybeSingle();
    if (profileError) throw profileError;

    const bannedUntil = (caller as { banned_until?: string }).banned_until;
    const banned = !!bannedUntil && new Date(bannedUntil).getTime() > Date.now();
    if (profile?.role !== 'admin' || banned) return res.status(403).json({ error: 'forbidden' });

    const body = (req.body && typeof req.body === 'object' ? req.body : {}) as Record<string, unknown>;

    switch (body.action) {
      case 'overview': {
        const { data, error } = await db.rpc('admin_overview');
        if (error) throw error;
        return res.status(200).json(data);
      }

      case 'users': {
        const page = Math.max(0, Math.trunc(Number(body.page)) || 0);
        const { data, error } = await db.rpc('admin_list_users', {
          p_search: String(body.search ?? '').trim().slice(0, 100),
          p_limit: PAGE_SIZE,
          p_offset: page * PAGE_SIZE,
        });
        if (error) throw error;
        return res.status(200).json({ users: data, page_size: PAGE_SIZE });
      }

      case 'audit': {
        const { data, error } = await db
          .from('admin_audit_log')
          .select('id, admin_email, action, target_email, created_at')
          .order('id', { ascending: false })
          .limit(100);
        if (error) throw error;
        return res.status(200).json({ items: data });
      }

      case 'promote':
      case 'demote':
      case 'block':
      case 'unblock': {
        const action = body.action;
        const targetId = String(body.user_id ?? '');
        if (!UUID.test(targetId)) return res.status(400).json({ error: 'invalid_user' });
        // Impede que o admin perca o próprio acesso; assim sempre resta um admin.
        if (targetId.toLowerCase() === caller.id) return res.status(400).json({ error: 'cannot_change_self' });

        const { data: targetData } = await db.auth.admin.getUserById(targetId);
        const target = targetData?.user;
        const { data: targetProfile, error: targetError } = await db
          .from('profiles')
          .select('role')
          .eq('id', targetId)
          .maybeSingle();
        if (targetError) throw targetError;
        if (!target || !targetProfile) return res.status(404).json({ error: 'user_not_found' });

        if (action === 'block' && targetProfile.role === 'admin') {
          return res.status(400).json({ error: 'target_is_admin' });
        }

        // Registra antes de agir: nenhuma ação fica sem histórico.
        const { data: log, error: logError } = await db
          .from('admin_audit_log')
          .insert({
            admin_id: caller.id,
            admin_email: caller.email,
            action,
            target_id: targetId,
            target_email: target.email,
          })
          .select('id')
          .single();
        if (logError) throw logError;

        const { error: actionError } =
          action === 'promote' || action === 'demote'
            ? await db
                .from('profiles')
                .update({ role: action === 'promote' ? 'admin' : 'member' })
                .eq('id', targetId)
            : await db.auth.admin.updateUserById(targetId, {
                ban_duration: action === 'block' ? BLOCK_DURATION : 'none',
              });
        if (actionError) {
          await db.from('admin_audit_log').delete().eq('id', log.id);
          throw actionError;
        }
        return res.status(200).json({ ok: true });
      }

      default:
        return res.status(400).json({ error: 'invalid_action' });
    }
  } catch (e: any) {
    console.error('admin failed', e?.message);
    return res.status(500).json({ error: 'admin_failed' });
  }
}
