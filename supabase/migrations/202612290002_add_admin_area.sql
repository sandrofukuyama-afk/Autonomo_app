-- ============================================================
-- Migration: add_admin_area
-- Description: Protects role/company changes and adds the admin area backend
-- ============================================================

-- 1) As políticas de profiles deixam o usuário editar a própria linha, inclusive
--    role e company_id. Só o servidor pode mudar esses campos.
--    SECURITY INVOKER de propósito: current_user precisa ser o papel da chamada
--    (os triggers de cadastro rodam como dono e continuam funcionando).
CREATE OR REPLACE FUNCTION public.protect_profile_privileges()
RETURNS trigger
LANGUAGE plpgsql
SET search_path = ''
AS $$
BEGIN
  IF current_user NOT IN ('anon', 'authenticated') THEN
    RETURN NEW;
  END IF;

  IF TG_OP = 'INSERT' THEN
    IF NEW.role IS DISTINCT FROM 'member'
       OR (NEW.company_id IS NOT NULL AND NEW.company_id <> NEW.id) THEN
      RAISE EXCEPTION 'role and company cannot be set by the user'
        USING ERRCODE = '42501';
    END IF;
  ELSIF NEW.role IS DISTINCT FROM OLD.role
     OR NEW.company_id IS DISTINCT FROM OLD.company_id THEN
    RAISE EXCEPTION 'role and company cannot be changed by the user'
      USING ERRCODE = '42501';
  END IF;

  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_protect_profile_privileges ON public.profiles;
CREATE TRIGGER trg_protect_profile_privileges
  BEFORE INSERT OR UPDATE ON public.profiles
  FOR EACH ROW EXECUTE FUNCTION public.protect_profile_privileges();

-- 2) Histórico das ações administrativas (acesso só pelo servidor).
CREATE TABLE IF NOT EXISTS public.admin_audit_log (
  id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  admin_id UUID NOT NULL,
  admin_email TEXT,
  action TEXT NOT NULL CHECK (action IN ('promote', 'demote', 'block', 'unblock')),
  target_id UUID NOT NULL,
  target_email TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
ALTER TABLE public.admin_audit_log ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.admin_audit_log FROM anon, authenticated;
GRANT SELECT, INSERT, DELETE ON public.admin_audit_log TO service_role;

-- 3) Consultas da área admin. Só contagens: nenhum valor financeiro é exposto.
CREATE OR REPLACE FUNCTION public.admin_overview()
RETURNS jsonb
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
  SELECT jsonb_build_object(
    'users', (SELECT count(*) FROM auth.users),
    'active_30d', (SELECT count(*) FROM auth.users
                   WHERE last_sign_in_at > now() - interval '30 days'),
    'new_30d', (SELECT count(*) FROM auth.users
                WHERE created_at > now() - interval '30 days'),
    'blocked', (SELECT count(*) FROM auth.users WHERE banned_until > now()),
    'admins', (SELECT count(*) FROM public.profiles p
               JOIN auth.users u ON u.id = p.id WHERE p.role = 'admin'),
    'last_backup_at', (SELECT max(created_at) FROM storage.objects
                       WHERE bucket_id = 'system_backups')
  );
$$;

CREATE OR REPLACE FUNCTION public.admin_list_users(
  p_search TEXT DEFAULT '',
  p_limit INT DEFAULT 50,
  p_offset INT DEFAULT 0
)
RETURNS TABLE (
  id UUID,
  email TEXT,
  full_name TEXT,
  business_name TEXT,
  role TEXT,
  blocked BOOLEAN,
  email_confirmed BOOLEAN,
  created_at TIMESTAMPTZ,
  last_sign_in_at TIMESTAMPTZ,
  entries_count BIGINT,
  expenses_count BIGINT,
  total_count BIGINT
)
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
  WITH filtered AS (
    SELECT u.id, u.email::text AS email, p.full_name, c.business_name,
           coalesce(p.role, 'member') AS role,
           coalesce(u.banned_until > now(), false) AS blocked,
           u.email_confirmed_at IS NOT NULL AS email_confirmed,
           u.created_at, u.last_sign_in_at, p.company_id
    FROM auth.users u
    LEFT JOIN public.profiles p ON p.id = u.id
    LEFT JOIN public.companies c ON c.id = p.company_id
    WHERE coalesce(p_search, '') = ''
       OR strpos(lower(concat_ws(' ', u.email, p.full_name, c.business_name)),
                 lower(p_search)) > 0
  )
  SELECT f.id, f.email, f.full_name, f.business_name, f.role, f.blocked,
         f.email_confirmed, f.created_at, f.last_sign_in_at,
         (SELECT count(*) FROM public.entries_v2 e WHERE e.company_id = f.company_id),
         (SELECT count(*) FROM public.expenses_v2 x WHERE x.company_id = f.company_id),
         count(*) OVER ()
  FROM filtered f
  ORDER BY f.created_at DESC, f.id
  LIMIT least(greatest(p_limit, 1), 100)
  OFFSET greatest(p_offset, 0);
$$;

REVOKE ALL ON FUNCTION public.admin_overview() FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.admin_list_users(TEXT, INT, INT) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.admin_overview() TO service_role;
GRANT EXECUTE ON FUNCTION public.admin_list_users(TEXT, INT, INT) TO service_role;
