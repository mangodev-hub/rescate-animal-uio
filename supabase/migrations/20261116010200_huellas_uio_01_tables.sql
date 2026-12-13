-- ═══════════════════════════════════════════════════════════════════════════
-- Huellas UIO · Esquema en Supabase (RF01–RF08)
--
-- Identidad: Supabase Auth (auth.users). Cada cuenta, incluida la anónima, tiene
-- un perfil en public.users creado por trigger. El backend (Prisma, rol postgres)
-- es el único que lee y escribe estas tablas; la Data API queda cerrada por RLS.
--
-- Los nombres de tipos, tablas y columnas coinciden con prisma/schema.prisma.
-- ═══════════════════════════════════════════════════════════════════════════

create extension if not exists postgis with schema extensions;

-- ── Tipos (mismos nombres que los enum de Prisma) ───────────────────────────
create type public."Role" as enum ('CIUDADANO', 'RESCATISTA', 'FUNDACION', 'ADMIN');
create type public."AccountStatus" as enum ('ACTIVO', 'PENDIENTE_VERIFICACION');
create type public."VerificationStatus" as enum ('VERIFICADO', 'POR_VERIFICAR', 'DESCARTADO');
create type public."Severity" as enum ('ESTABLE', 'NECESITA_AYUDA', 'URGENTE');

-- ── RF01 · Perfil de la app (1:1 con auth.users) ────────────────────────────
create table public.users (
  id                 uuid primary key references auth.users (id) on delete cascade,
  email              text,
  name               text not null default '',
  role               public."Role" not null default 'CIUDADANO',
  status             public."AccountStatus" not null default 'ACTIVO',
  phone              text,
  coverage_zone      text,
  -- email | google | facebook | anonymous
  auth_provider      text not null default 'email',
  is_anonymous       boolean not null default false,
  email_confirmed_at timestamp(3),
  -- false hasta elegir rol (login social por primera vez).
  profile_completed  boolean not null default false,
  created_at         timestamp(3) not null default current_timestamp,
  updated_at         timestamp(3) not null default current_timestamp
);
create unique index users_email_key on public.users (email);
create index users_role_status_idx on public.users (role, status);

comment on table public.users is
  'RF01: perfil de cada cuenta de Supabase Auth (rol, verificación, contacto). Lo crea el trigger on_auth_user_created_huellas.';

-- ── RF02–RF07 · Reportes ────────────────────────────────────────────────────
create table public.reports (
  id                   text primary key default gen_random_uuid()::text,
  tracking_code        text not null,
  photo_url            text not null,
  is_animal_detected   boolean not null default true,
  confidence_score     double precision not null default 1.0,
  detected_label       text,
  verification_status  public."VerificationStatus" not null default 'VERIFICADO',
  discard_reason       text,
  description          text,
  status               text not null default 'REPORTADO',
  created_at           timestamp(3) not null default current_timestamp,
  updated_at           timestamp(3) not null default current_timestamp,
  latitude             double precision,
  longitude            double precision,
  sector               text,
  -- RF04/RF06: punto calculado por la base; índice GIST para ST_DWithin.
  location             extensions.geography(Point, 4326) generated always as (
                         case
                           when latitude is not null and longitude is not null
                             then extensions.st_setsrid(extensions.st_makepoint(longitude, latitude), 4326)::extensions.geography
                         end
                       ) stored,
  severity             public."Severity",
  conditions           text[] not null default array[]::text[],
  parent_report_id     text references public.reports (id) on delete set null on update cascade,
  linked_reports_count integer not null default 0,
  user_id              uuid references public.users (id) on delete set null on update cascade,

  -- RF07: alfabeto sin caracteres ambiguos, 8 a 10 caracteres.
  constraint reports_tracking_code_format check (tracking_code ~ '^[A-Z0-9]{8,10}$'),
  constraint reports_status_check check (
    status in ('REPORTADO', 'EN_RUTA', 'RESCATADO', 'RESUELTO', 'CERRADO', 'CANCELADO', 'DESCARTADO')
  ),
  -- RF05: solo condiciones conocidas.
  constraint reports_conditions_check check (
    conditions <@ array['HERIDO', 'ATROPELLADO', 'SIN_COMIDA', 'ATRAPADO']::text[]
  ),
  constraint reports_coordinates_check check (
    (latitude is null) = (longitude is null)
    and (latitude is null or (latitude between -90 and 90 and longitude between -180 and 180))
  ),
  constraint reports_parent_not_self check (parent_report_id is null or parent_report_id <> id)
);
create unique index reports_tracking_code_key on public.reports (tracking_code);
-- Una foto subida solo puede generar un reporte (idempotencia ante doble envío).
create unique index reports_photo_url_key on public.reports (photo_url);
create index reports_created_at_idx on public.reports (created_at);
create index reports_location_gist_idx on public.reports using gist (location);
create index reports_user_id_idx on public.reports (user_id);
create index reports_parent_report_id_idx on public.reports (parent_report_id);
create index reports_inbox_idx on public.reports (status, verification_status) where parent_report_id is null;

-- ── RF08 · Bitácora pública de atención ─────────────────────────────────────
create table public.report_notes (
  id         text primary key default gen_random_uuid()::text,
  report_id  text not null references public.reports (id) on delete cascade on update cascade,
  author_id  uuid references public.users (id) on delete set null on update cascade,
  status     text not null,
  note       text,
  created_at timestamp(3) not null default current_timestamp
);
create index report_notes_report_id_created_at_idx on public.report_notes (report_id, created_at);
create index report_notes_author_id_idx on public.report_notes (author_id);

-- ── RF02/RF03 · Fotos subidas y su análisis de IA ───────────────────────────
-- El resultado de la IA queda en el servidor (el cliente no puede falsificarlo),
-- se limita cuántas fotos pendientes sube cada persona y se borran las huérfanas.
create table public.photo_uploads (
  id                 text primary key default gen_random_uuid()::text,
  photo_url          text not null,
  storage_path       text not null,
  -- 'user:<uuid>' (sesión normal o anónima) o 'ip:<sha256>' (sin sesión).
  uploader_key       text not null,
  uploader_id        uuid references public.users (id) on delete set null,
  is_animal_detected boolean not null,
  confidence         double precision not null,
  detected_label     text not null,
  created_at         timestamp(3) not null default current_timestamp,
  expires_at         timestamp(3) not null,
  consumed_at        timestamp(3),
  report_id          text references public.reports (id) on delete set null
);
create unique index photo_uploads_photo_url_key on public.photo_uploads (photo_url);
create index photo_uploads_uploader_key_idx on public.photo_uploads (uploader_key, created_at);
create index photo_uploads_pending_expiry_idx on public.photo_uploads (expires_at) where consumed_at is null;
create index photo_uploads_uploader_id_idx on public.photo_uploads (uploader_id);
create index photo_uploads_report_id_idx on public.photo_uploads (report_id);

-- Seguridad: la Data API (anon / authenticated) no accede a estas tablas; solo el backend
-- (rol postgres vía Prisma). Cada usuario puede leer su propio perfil.
alter table public.users enable row level security;
alter table public.reports enable row level security;
alter table public.report_notes enable row level security;
alter table public.photo_uploads enable row level security;

create policy "Cada usuario lee su propio perfil"
  on public.users for select
  to authenticated
  using ((select auth.uid()) = id);
