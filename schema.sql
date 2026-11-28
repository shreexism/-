-- Run this in Supabase SQL Editor after creating your project.
-- This is a single-couple app: only the two user IDs added to couple_members can read/write shared rows.

create table if not exists public.couple_members (
  user_id uuid primary key references auth.users(id) on delete cascade,
  display_name text not null check (char_length(display_name) between 1 and 40),
  created_at timestamptz not null default now()
);

create table if not exists public.daily_moods (
  pet_name text primary key check (pet_name in ('Meo','Yoru')),
  mood text not null check (mood in ('Happy','Sad','Angry','Sleeping','Love','Music')),
  updated_by uuid not null references auth.users(id),
  updated_at timestamptz not null default now()
);

create table if not exists public.notes (
  id bigint generated always as identity primary key,
  body text not null check (char_length(body) between 1 and 2000),
  user_id uuid not null references auth.users(id),
  author_label text,
  created_at timestamptz not null default now()
);

create table if not exists public.activity (
  id bigint generated always as identity primary key,
  kind text not null check (kind in ('heart','kiss')),
  amount integer not null default 1 check (amount between 1 and 10),
  user_id uuid not null references auth.users(id),
  created_at timestamptz not null default now()
);

create table if not exists public.photos (
  id bigint generated always as identity primary key,
  image_path text not null,
  image_url text not null,
  caption text check (char_length(caption) <= 180),
  user_id uuid not null references auth.users(id),
  author_label text,
  created_at timestamptz not null default now()
);

create table if not exists public.messages (
  id bigint generated always as identity primary key,
  body text check (char_length(body) <= 3000),
  image_path text,
  image_url text,
  user_id uuid not null references auth.users(id),
  author_label text,
  created_at timestamptz not null default now(),
  constraint message_has_content check (
    (coalesce(char_length(trim(body)),0) > 0) or image_path is not null
  )
);

create or replace function public.is_couple_member()
returns boolean language sql security definer stable
set search_path = public
as $$
  select exists(select 1 from public.couple_members where user_id = auth.uid());
$$;

alter table public.couple_members enable row level security;
alter table public.daily_moods enable row level security;
alter table public.notes enable row level security;
alter table public.activity enable row level security;
alter table public.photos enable row level security;
alter table public.messages enable row level security;

-- Members can see the allowlist, but cannot add themselves or other users.
create policy "members can view couple members" on public.couple_members
for select to authenticated using (public.is_couple_member());

create policy "members read moods" on public.daily_moods
for select to authenticated using (public.is_couple_member());
create policy "members insert moods" on public.daily_moods
for insert to authenticated with check (public.is_couple_member() and updated_by = auth.uid());
create policy "members update moods" on public.daily_moods
for update to authenticated using (public.is_couple_member()) with check (public.is_couple_member() and updated_by = auth.uid());

create policy "members read notes" on public.notes
for select to authenticated using (public.is_couple_member());
create policy "members add notes" on public.notes
for insert to authenticated with check (public.is_couple_member() and user_id = auth.uid());

create policy "members read activity" on public.activity
for select to authenticated using (public.is_couple_member());
create policy "members add activity" on public.activity
for insert to authenticated with check (public.is_couple_member() and user_id = auth.uid());

create policy "members read photos" on public.photos
for select to authenticated using (public.is_couple_member());
create policy "members add photos" on public.photos
for insert to authenticated with check (public.is_couple_member() and user_id = auth.uid());

create policy "members read messages" on public.messages
for select to authenticated using (public.is_couple_member());
create policy "members add messages" on public.messages
for insert to authenticated with check (public.is_couple_member() and user_id = auth.uid());

-- Private image bucket. Objects are only accessible to the two allowlisted accounts.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('couple-images','couple-images',false,8388608,
  array['image/jpeg','image/png','image/webp','image/gif'])
on conflict (id) do update set public=false, file_size_limit=8388608;

create policy "couple members read images" on storage.objects
for select to authenticated using (
  bucket_id = 'couple-images' and public.is_couple_member()
);
create policy "couple members upload own folder" on storage.objects
for insert to authenticated with check (
  bucket_id = 'couple-images'
  and public.is_couple_member()
  and (storage.foldername(name))[1] = auth.uid()::text
);
create policy "couple members delete own images" on storage.objects
for delete to authenticated using (
  bucket_id = 'couple-images'
  and public.is_couple_member()
  and (storage.foldername(name))[1] = auth.uid()::text
);

-- Enable Realtime for shared tables. If already in publication, ignore duplicate errors.
do $$ begin
  alter publication supabase_realtime add table public.daily_moods;
exception when duplicate_object then null; end $$;
do $$ begin
  alter publication supabase_realtime add table public.notes;
exception when duplicate_object then null; end $$;
do $$ begin
  alter publication supabase_realtime add table public.activity;
exception when duplicate_object then null; end $$;
do $$ begin
  alter publication supabase_realtime add table public.photos;
exception when duplicate_object then null; end $$;
do $$ begin
  alter publication supabase_realtime add table public.messages;
exception when duplicate_object then null; end $$;
