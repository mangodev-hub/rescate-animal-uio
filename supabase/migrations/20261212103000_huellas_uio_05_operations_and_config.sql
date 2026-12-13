-- ═══════════════════════════════════════════════════════════════════════════
-- Huellas UIO · Migración 05: Priorización multicriterio, asignación, pares
-- duplicados y configuración operativa (HU09–HU13)
-- ═══════════════════════════════════════════════════════════════════════════

-- HU11: asignación de casos a un rescatista o fundación verificada.
alter table public.reports
  add column if not exists assigned_to_id uuid references public.users (id) on delete set null on update cascade,
  add column if not exists assigned_at timestamp(3);

create index if not exists reports_assigned_to_id_idx
  on public.reports (assigned_to_id);

-- HU10: pares de reportes marcados como «Son distintos» para no volver a sugerirlos.
create table if not exists public.dismissed_duplicate_pairs (
  id              text primary key default gen_random_uuid()::text,
  report_a_id     text not null references public.reports (id) on delete cascade on update cascade,
  report_b_id     text not null references public.reports (id) on delete cascade on update cascade,
  dismissed_by_id uuid references public.users (id) on delete set null on update cascade,
  created_at      timestamp(3) not null default current_timestamp,
  constraint dismissed_pairs_order check (report_a_id < report_b_id)
);

create unique index if not exists dismissed_duplicate_pairs_pair_key
  on public.dismissed_duplicate_pairs (report_a_id, report_b_id);

alter table public.dismissed_duplicate_pairs enable row level security;

-- HU12: parámetros configurables de duplicados y priorización multicriterio.
create table if not exists public.system_config (
  id                           text primary key default 'default',
  duplicate_radius_meters      integer not null default 300
    check (duplicate_radius_meters between 20 and 10000),
  duplicate_window_minutes     integer not null default 2880
    check (duplicate_window_minutes between 5 and 43200),
  duplicate_min_text_similarity double precision not null default 0.10
    check (duplicate_min_text_similarity between 0 and 1),
  weight_severity              double precision not null default 0.55
    check (weight_severity >= 0),
  weight_age                   double precision not null default 0.25
    check (weight_age >= 0),
  weight_distance              double precision not null default 0.20
    check (weight_distance >= 0),
  updated_at                   timestamp(3) not null default current_timestamp,
  updated_by_id                uuid references public.users (id) on delete set null on update cascade
);

insert into public.system_config (id)
values ('default')
on conflict (id) do nothing;

alter table public.system_config enable row level security;
