-- ToDo: tables for syncing tasks between Macs.
-- Run in Supabase › SQL Editor. Safe to run again.

-- Stamps server time on every write, and keeps the newest copy: a copy older than the one
-- already stored (by the Mac's own clock) is ignored, so a late, stale upload cannot win.
create or replace function public.todo_touch_updated_at()
returns trigger language plpgsql set search_path = '' as $$
begin
  if tg_op = 'UPDATE' and new.client_updated_at < old.client_updated_at then
    return null;
  end if;
  new.updated_at := clock_timestamp();
  return new;
end $$;

-- Tasks -----------------------------------------------------------------
create table if not exists public.tasks (
  id                uuid not null,
  user_id           uuid not null default auth.uid() references auth.users on delete cascade,
  title             text not null,
  day               text not null,
  minutes           int,
  important         boolean not null default false,
  repeat_rule       text not null default 'none',
  reminder          text not null default 'off',
  icon              text not null default '✨',
  color             text not null default 'violet',
  duration          int,
  created_at        timestamptz not null default now(),
  deleted           boolean not null default false,
  client_updated_at timestamptz not null,
  updated_at        timestamptz not null default clock_timestamp(),
  primary key (user_id, id)
);
create index if not exists tasks_user_updated on public.tasks (user_id, updated_at);

-- Ticks (one row per task and day) ------------------------------------------
create table if not exists public.completions (
  user_id           uuid not null default auth.uid() references auth.users on delete cascade,
  task_id           uuid not null,
  day               text not null,
  done              boolean not null default true,
  client_updated_at timestamptz not null,
  updated_at        timestamptz not null default clock_timestamp(),
  primary key (user_id, task_id, day)
);
create index if not exists completions_user_updated on public.completions (user_id, updated_at);

-- Day notes -----------------------------------------------------------------
create table if not exists public.notes (
  user_id           uuid not null default auth.uid() references auth.users on delete cascade,
  day               text not null,
  text              text not null default '',
  client_updated_at timestamptz not null,
  updated_at        timestamptz not null default clock_timestamp(),
  primary key (user_id, day)
);
create index if not exists notes_user_updated on public.notes (user_id, updated_at);

-- Server time on every write, so "what changed since" works across Macs -----
drop trigger if exists tasks_touch on public.tasks;
create trigger tasks_touch before insert or update on public.tasks
  for each row execute function public.todo_touch_updated_at();
drop trigger if exists completions_touch on public.completions;
create trigger completions_touch before insert or update on public.completions
  for each row execute function public.todo_touch_updated_at();
drop trigger if exists notes_touch on public.notes;
create trigger notes_touch before insert or update on public.notes
  for each row execute function public.todo_touch_updated_at();

-- Signed-in users may use the tables (no access at all for anonymous callers) ----
revoke all on public.tasks, public.completions, public.notes from anon;
grant select, insert, update on public.tasks, public.completions, public.notes to authenticated;

-- Everyone sees and changes only their own rows ------------------------------
alter table public.tasks enable row level security;
alter table public.completions enable row level security;
alter table public.notes enable row level security;

drop policy if exists "own tasks" on public.tasks;
create policy "own tasks" on public.tasks for all to authenticated
  using (user_id = auth.uid()) with check (user_id = auth.uid());
drop policy if exists "own completions" on public.completions;
create policy "own completions" on public.completions for all to authenticated
  using (user_id = auth.uid()) with check (user_id = auth.uid());
drop policy if exists "own notes" on public.notes;
create policy "own notes" on public.notes for all to authenticated
  using (user_id = auth.uid()) with check (user_id = auth.uid());
