-- Shadynasty Draft Lottery: shared live state for host + viewers.
-- Paste this whole file into Supabase → SQL Editor → New query → Run.
-- Safe to run more than once.

-- One row per lottery (keyed by Sleeper league ID). `state` holds the sealed
-- draw result and which picks have been revealed.
create table if not exists public.lottery_state (
  id         text primary key,
  state      jsonb not null,
  updated_at timestamptz not null default now()
);

-- Row-level security: everyone may watch, only a signed-in user (the host) may change it.
-- Public sign-ups are turned off in the dashboard, so the only signed-in user is you.
alter table public.lottery_state enable row level security;

drop policy if exists "Anyone can watch"   on public.lottery_state;
drop policy if exists "Host can insert"    on public.lottery_state;
drop policy if exists "Host can update"    on public.lottery_state;
drop policy if exists "Host can delete"    on public.lottery_state;

create policy "Anyone can watch" on public.lottery_state
  for select to anon, authenticated using (true);
create policy "Host can insert" on public.lottery_state
  for insert to authenticated with check (true);
create policy "Host can update" on public.lottery_state
  for update to authenticated using (true) with check (true);
create policy "Host can delete" on public.lottery_state
  for delete to authenticated using (true);

grant select on public.lottery_state to anon, authenticated;
grant insert, update, delete on public.lottery_state to authenticated;

-- Push row changes to viewers in real time.
do $$
begin
  if not exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'lottery_state'
  ) then
    alter publication supabase_realtime add table public.lottery_state;
  end if;
end $$;
