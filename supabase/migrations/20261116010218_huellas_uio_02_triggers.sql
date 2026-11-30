-- Huellas UIO · Triggers (updated_at, contador RF06, perfiles de Supabase Auth) y perfiles de cuentas existentes.

-- updated_at automático (Prisma también lo envía; esto cubre cambios hechos por SQL).
create or replace function public.set_updated_at()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.updated_at := current_timestamp;
  return new;
end;
$$;

create trigger users_set_updated_at
  before update on public.users
  for each row execute function public.set_updated_at();

create trigger reports_set_updated_at
  before update on public.reports
  for each row execute function public.set_updated_at();

-- RF06: el contador de reportes unidos lo mantiene la base, nunca el cliente.
create or replace function public.refresh_linked_reports_count()
returns trigger
language plpgsql
set search_path = ''
as $$
declare
  parent_id text;
begin
  for parent_id in
    select distinct p from unnest(array[
      case when tg_op in ('INSERT', 'UPDATE') then new.parent_report_id end,
      case when tg_op in ('UPDATE', 'DELETE') then old.parent_report_id end
    ]) as p where p is not null
  loop
    update public.reports r
       set linked_reports_count = (select count(*) from public.reports c where c.parent_report_id = parent_id)
     where r.id = parent_id;
  end loop;
  return null;
end;
$$;

create trigger reports_linked_count_ins
  after insert on public.reports
  for each row when (new.parent_report_id is not null)
  execute function public.refresh_linked_reports_count();

create trigger reports_linked_count_upd
  after update of parent_report_id on public.reports
  for each row when (old.parent_report_id is distinct from new.parent_report_id)
  execute function public.refresh_linked_reports_count();

create trigger reports_linked_count_del
  after delete on public.reports
  for each row when (old.parent_report_id is not null)
  execute function public.refresh_linked_reports_count();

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

-- Mantiene correo, confirmación y conversión anónimo → permanente sincronizados.
create or replace function public.handle_auth_user_updated()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  update public.users
     set email              = nullif(lower(btrim(coalesce(new.email, ''))), ''),
         is_anonymous       = coalesce(new.is_anonymous, false),
         email_confirmed_at = new.email_confirmed_at,
         auth_provider      = case
                                when old.is_anonymous and not coalesce(new.is_anonymous, false)
                                  then coalesce(new.raw_app_meta_data ->> 'provider', 'email')
                                else auth_provider
                              end
   where id = new.id;
  return new;
end;
$$;

create trigger on_auth_user_created_huellas
  after insert on auth.users
  for each row execute function public.handle_new_auth_user();

create trigger on_auth_user_updated_huellas
  after update of email, is_anonymous, email_confirmed_at on auth.users
  for each row
  when (
    old.email is distinct from new.email
    or old.is_anonymous is distinct from new.is_anonymous
    or old.email_confirmed_at is distinct from new.email_confirmed_at
  )
  execute function public.handle_auth_user_updated();

-- Perfiles para las cuentas que ya existían en el proyecto.
insert into public.users (
  id, email, name, role, status, auth_provider, is_anonymous, email_confirmed_at, profile_completed, created_at
)
select u.id,
       nullif(lower(btrim(coalesce(u.email, ''))), ''),
       left(coalesce(
         nullif(btrim(u.raw_user_meta_data ->> 'name'), ''),
         nullif(btrim(u.raw_user_meta_data ->> 'full_name'), ''),
         split_part(coalesce(u.email, ''), '@', 1)
       ), 120),
       'CIUDADANO', 'ACTIVO',
       coalesce(u.raw_app_meta_data ->> 'provider', 'email'),
       coalesce(u.is_anonymous, false),
       u.email_confirmed_at,
       true,
       u.created_at
  from auth.users u
on conflict (id) do nothing;
