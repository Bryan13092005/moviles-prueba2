create extension if not exists pgcrypto;

create table if not exists public.locations (
  id uuid primary key default gen_random_uuid(),
  expedition_id text not null default 'EXP-COTOPAXI-01'
    check (expedition_id = 'EXP-COTOPAXI-01'),
  participant_id text not null,
  latitude double precision not null check (latitude between -90 and 90),
  longitude double precision not null check (longitude between -180 and 180),
  altitude_m double precision,
  accuracy_m double precision,
  recorded_at timestamptz not null default now(),
  unique (expedition_id, participant_id)
);

create table if not exists public.fall_events (
  id uuid primary key default gen_random_uuid(),
  expedition_id text not null default 'EXP-COTOPAXI-01'
    check (expedition_id = 'EXP-COTOPAXI-01'),
  andinista_id text not null default 'AND-01',
  latitude double precision not null check (latitude between -90 and 90),
  longitude double precision not null check (longitude between -180 and 180),
  detected_at timestamptz not null default now()
);

create table if not exists public.messages (
  id uuid primary key default gen_random_uuid(),
  expedition_id text not null default 'EXP-COTOPAXI-01'
    check (expedition_id = 'EXP-COTOPAXI-01'),
  sender_role text not null check (sender_role in ('andinista', 'rescatista', 'sistema')),
  sender_id text,
  content text not null,
  created_at timestamptz not null default now()
);

grant select, insert, update on public.locations to anon;
grant select, insert on public.fall_events to anon;
grant select, insert on public.messages to anon;

alter table public.locations enable row level security;
alter table public.fall_events enable row level security;
alter table public.messages enable row level security;

drop policy if exists "Expedition clients can read locations"
  on public.locations;
create policy "Expedition clients can read locations"
  on public.locations for select to anon
  using (expedition_id = 'EXP-COTOPAXI-01');

drop policy if exists "Expedition clients can insert locations"
  on public.locations;
create policy "Expedition clients can insert locations"
  on public.locations for insert to anon
  with check (expedition_id = 'EXP-COTOPAXI-01');

drop policy if exists "Expedition clients can update locations"
  on public.locations;
create policy "Expedition clients can update locations"
  on public.locations for update to anon
  using (expedition_id = 'EXP-COTOPAXI-01')
  with check (expedition_id = 'EXP-COTOPAXI-01');

drop policy if exists "Expedition clients can read fall events"
  on public.fall_events;
create policy "Expedition clients can read fall events"
  on public.fall_events for select to anon
  using (expedition_id = 'EXP-COTOPAXI-01');

drop policy if exists "Expedition clients can insert fall events"
  on public.fall_events;
create policy "Expedition clients can insert fall events"
  on public.fall_events for insert to anon
  with check (expedition_id = 'EXP-COTOPAXI-01');

drop policy if exists "Expedition clients can read messages"
  on public.messages;
create policy "Expedition clients can read messages"
  on public.messages for select to anon
  using (expedition_id = 'EXP-COTOPAXI-01');

drop policy if exists "Expedition clients can insert messages"
  on public.messages;
create policy "Expedition clients can insert messages"
  on public.messages for insert to anon
  with check (expedition_id = 'EXP-COTOPAXI-01');

do $$
begin
  if not exists (
    select 1
    from pg_publication_tables
    where pubname = 'supabase_realtime'
      and schemaname = 'public'
      and tablename = 'locations'
  ) then
    alter publication supabase_realtime add table public.locations;
  end if;

  if not exists (
    select 1
    from pg_publication_tables
    where pubname = 'supabase_realtime'
      and schemaname = 'public'
      and tablename = 'fall_events'
  ) then
    alter publication supabase_realtime add table public.fall_events;
  end if;

  if not exists (
    select 1
    from pg_publication_tables
    where pubname = 'supabase_realtime'
      and schemaname = 'public'
      and tablename = 'messages'
  ) then
    alter publication supabase_realtime add table public.messages;
  end if;
end
$$;
