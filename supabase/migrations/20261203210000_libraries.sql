-- Libraries: each one is a workspace; members, books and loans will
-- point to it with library_id. Anyone may read the list (the app shows
-- it before sign-in); only the service role writes for now.
create table public.libraries (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  city text not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

alter table public.libraries enable row level security;

create policy "Libraries are readable by everyone"
  on public.libraries for select
  using (true);

insert into public.libraries (name, city)
values ('Районна бібліотека №1', 'Київ');
