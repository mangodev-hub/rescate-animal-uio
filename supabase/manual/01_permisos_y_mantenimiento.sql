-- ═══════════════════════════════════════════════════════════════════════════
-- Huellas UIO · Ajustes que debes ejecutar TÚ en el SQL Editor de Supabase
-- (el conector MCP rechaza automáticamente sentencias DROP / REVOKE / DELETE).
--
-- Nada de esto bloquea las pruebas: RLS ya impide el acceso de la Data API.
-- Es endurecimiento y mantenimiento. Se puede ejecutar varias veces.
-- ═══════════════════════════════════════════════════════════════════════════

-- 1) El trigger del proyecto anterior (perfiles de adopción) deja de usarse.
--    Su función crear_perfil_automatico() y la tabla perfiles se conservan.
drop trigger if exists on_auth_user_created on auth.users;

-- 2) Las funciones internas no se pueden invocar desde la Data API.
revoke execute on function public.handle_new_auth_user() from public, anon, authenticated;
revoke execute on function public.handle_auth_user_updated() from public, anon, authenticated;
revoke execute on function public.refresh_linked_reports_count() from public, anon, authenticated;
revoke execute on function public.set_updated_at() from public, anon, authenticated;

-- 3) Permisos explícitos (defensa en profundidad además de RLS).
revoke all on public.reports, public.report_notes, public.photo_uploads from anon, authenticated;
revoke insert, update, delete, truncate on public.users from anon, authenticated;
revoke all on public.users from anon;

-- 4) Limpieza diaria (03:30 UTC) de cuentas anónimas de más de 30 días sin reportes.
create extension if not exists pg_cron;

create or replace function public.purge_stale_anonymous_users()
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  removed integer;
begin
  with gone as (
    delete from auth.users u
     where u.is_anonymous
       and u.created_at < now() - interval '30 days'
       and not exists (select 1 from public.reports r where r.user_id = u.id)
    returning 1
  )
  select count(*) into removed from gone;
  return removed;
end;
$$;

revoke execute on function public.purge_stale_anonymous_users() from public, anon, authenticated;

select cron.unschedule('huellas-purge-anonymous-users')
 where exists (select 1 from cron.job where jobname = 'huellas-purge-anonymous-users');
select cron.schedule('huellas-purge-anonymous-users', '30 3 * * *', 'select public.purge_stale_anonymous_users()');

-- 5) Avisos del Security Advisor sobre funciones del proyecto anterior.
--    rls_auto_enable() es un event trigger: no necesita EXECUTE para anon/authenticated.
revoke execute on function public.rls_auto_enable() from public, anon, authenticated;
--    Opcional (solo si ya no usarás la app de adopción; sus políticas RLS podrían usarlas):
-- revoke execute on function public.crear_perfil_automatico() from public, anon, authenticated;
-- revoke execute on function public.obtener_rol_usuario() from public, anon, authenticated;

-- 6) Crear el ADMIN: regístrate en la app con tu correo, confírmalo y ejecuta:
-- update public.users set role = 'ADMIN', status = 'ACTIVO', profile_completed = true
--  where email = 'tu-correo@ejemplo.com';
