-- Huellas UIO · Corrige handle_new_auth_user(): la lista de columnas incluía created_at
-- sin su valor ("INSERT has more target columns than expressions"), lo que hacía fallar
-- todo registro nuevo en Supabase Auth (correo, Google/Facebook y sesiones anónimas).

-- RF01: crea el perfil al registrarse (correo, Google/Facebook o anónimo).
-- El rol solo se toma de los metadatos si es autoasignable: nadie se registra como ADMIN.
create or replace function public.handle_new_auth_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  meta      jsonb := coalesce(new.raw_user_meta_data, '{}'::jsonb);
  requested text  := upper(btrim(coalesce(meta ->> 'role', '')));
  v_role    public."Role";
  v_email   text  := nullif(lower(btrim(coalesce(new.email, ''))), '');
  v_name    text;
begin
  v_role := case
    when requested in ('CIUDADANO', 'RESCATISTA', 'FUNDACION') then requested::public."Role"
    else 'CIUDADANO'::public."Role"
  end;
  v_name := left(coalesce(
    nullif(btrim(meta ->> 'name'), ''),
    nullif(btrim(meta ->> 'full_name'), ''),
    split_part(coalesce(v_email, ''), '@', 1)
  ), 120);

  insert into public.users (
    id, email, name, role, status, phone, coverage_zone,
    auth_provider, is_anonymous, email_confirmed_at, profile_completed, created_at
  ) values (
    new.id,
    v_email,
    coalesce(v_name, ''),
    v_role,
    case when v_role in ('RESCATISTA', 'FUNDACION')
      then 'PENDIENTE_VERIFICACION'::public."AccountStatus"
      else 'ACTIVO'::public."AccountStatus" end,
    left(nullif(btrim(meta ->> 'phone'), ''), 30),
    left(nullif(btrim(coalesce(meta ->> 'coverage_zone', meta ->> 'coverageZone')), ''), 120),
    coalesce(new.raw_app_meta_data ->> 'provider', case when new.is_anonymous then 'anonymous' else 'email' end),
    coalesce(new.is_anonymous, false),
    new.email_confirmed_at,
    -- El registro con correo envía el rol; el login social lo elige después.
    requested <> '',
    -- Columna `timestamp` sin zona (Prisma): se guarda en UTC.
    coalesce(new.created_at, now()) at time zone 'utc'
  )
  on conflict (id) do nothing;
  return new;
end;
$$;
