-- Checks the server-side rules of schema.sql. Each block raises an exception on failure.
\set ON_ERROR_STOP on
insert into auth.users values ('11111111-1111-1111-1111-111111111111'), ('22222222-2222-2222-2222-222222222222');
grant select, insert, update on public.tasks, public.completions, public.notes to authenticated;
set role authenticated;

-- 1. A newer copy wins; an older one arriving later is ignored.
set test.uid = '11111111-1111-1111-1111-111111111111';
insert into public.tasks (id, title, day, client_updated_at)
  values ('aaaaaaaa-0000-0000-0000-000000000001', 'new', '2026-12-11', '2026-12-11T10:00:00Z')
  on conflict (user_id, id) do update set title = excluded.title, client_updated_at = excluded.client_updated_at;
insert into public.tasks (id, title, day, client_updated_at)
  values ('aaaaaaaa-0000-0000-0000-000000000001', 'old', '2026-12-11', '2026-12-11T09:00:00Z')
  on conflict (user_id, id) do update set title = excluded.title, client_updated_at = excluded.client_updated_at;
do $$ begin
  if (select title from public.tasks) <> 'new' then raise exception 'older copy overwrote newer'; end if;
end $$;

-- 2. Same task id under another account: allowed, and each sees only its own.
set test.uid = '22222222-2222-2222-2222-222222222222';
insert into public.tasks (id, title, day, client_updated_at)
  values ('aaaaaaaa-0000-0000-0000-000000000001', 'b', '2026-12-11', '2026-12-11T11:00:00Z')
  on conflict (user_id, id) do update set title = excluded.title, client_updated_at = excluded.client_updated_at;
do $$ begin
  if (select count(*) from public.tasks) <> 1 or (select title from public.tasks) <> 'b' then
    raise exception 'RLS: account B sees the wrong rows';
  end if;
end $$;

-- 3. Notes follow the same newest-wins rule.
insert into public.notes (day, text, client_updated_at) values ('2026-12-11', 'new', '2026-12-11T10:00:00Z')
  on conflict (user_id, day) do update set text = excluded.text, client_updated_at = excluded.client_updated_at;
insert into public.notes (day, text, client_updated_at) values ('2026-12-11', 'old', '2026-12-11T09:00:00Z')
  on conflict (user_id, day) do update set text = excluded.text, client_updated_at = excluded.client_updated_at;
do $$ begin
  if (select text from public.notes) <> 'new' then raise exception 'older note overwrote newer'; end if;
end $$;
select 'ALL SERVER RULES OK';
