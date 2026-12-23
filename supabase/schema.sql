-- TitanSplit v3 Cloud Sync Schema (Supabase PostgreSQL)
-- Run this once in your Supabase Dashboard -> SQL Editor.

create table if not exists public.user_backups (
    user_id uuid primary key references auth.users(id) on delete cascade,
    email text not null,
    payload_json text not null,
    updated_at timestamptz not null default now()
);

alter table public.user_backups enable row level security;

-- Each signed-in user can only read, insert, and update their own backup row.
create policy "Users can view their own backup"
on public.user_backups
for select
using (auth.uid() = user_id);

create policy "Users can insert their own backup"
on public.user_backups
for insert
with check (auth.uid() = user_id);

create policy "Users can update their own backup"
on public.user_backups
for update
using (auth.uid() = user_id)
with check (auth.uid() = user_id);
