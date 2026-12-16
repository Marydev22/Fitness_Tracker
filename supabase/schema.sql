-- ════════════════════════════════════════════════════════════════════
-- Historial de actividad física - Fitness Tracker
-- Ejecutar una vez en Supabase: Dashboard > SQL Editor > New query > Run
-- ════════════════════════════════════════════════════════════════════

create table if not exists public.activity_records (
  id               uuid primary key default gen_random_uuid(),
  activity_type    text        not null
                   check (activity_type in ('walking', 'running', 'cycling', 'gym', 'other')),
  started_at       timestamptz not null,
  duration_minutes integer     not null check (duration_minutes > 0),
  distance_km      numeric(8, 2) not null default 0 check (distance_km >= 0),
  steps            integer     not null default 0 check (steps >= 0),
  calories         numeric(8, 1) not null default 0 check (calories >= 0),
  notes            text,
  created_at       timestamptz not null default now()
);

create index if not exists activity_records_started_at_idx
  on public.activity_records (started_at desc);

-- Permisos a nivel de TABLA para el rol "anon" (la clave publishable).
-- En los proyectos nuevos de Supabase las tablas creadas por SQL ya no dan
-- estos permisos automáticamente; sin ellos la API responde
-- "permission denied for table activity_records" (código 42501).
grant select, insert, update, delete on public.activity_records to anon;

-- Row Level Security: Supabase expone la tabla por la API REST, así que
-- RLS debe estar activado y solo se permite lo que digan las políticas.
alter table public.activity_records enable row level security;

-- La app no tiene login en Supabase (el acceso se protege con la huella en
-- el dispositivo), así que estas políticas dejan al rol "anon" (la clave
-- publishable) hacer el CRUD completo. Es suficiente para un deber, pero
-- cualquiera que tenga la clave podría leer o modificar los registros.
-- En producción: usar Supabase Auth, añadir una columna user_id y
-- políticas con "auth.uid() = user_id".
drop policy if exists "anon_select_activity" on public.activity_records;
drop policy if exists "anon_insert_activity" on public.activity_records;
drop policy if exists "anon_update_activity" on public.activity_records;
drop policy if exists "anon_delete_activity" on public.activity_records;

create policy "anon_select_activity" on public.activity_records
  for select to anon using (true);
create policy "anon_insert_activity" on public.activity_records
  for insert to anon with check (true);
create policy "anon_update_activity" on public.activity_records
  for update to anon using (true) with check (true);
create policy "anon_delete_activity" on public.activity_records
  for delete to anon using (true);
