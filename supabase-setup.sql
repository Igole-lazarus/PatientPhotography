-- Run this in the Supabase SQL Editor.
-- In Supabase Auth, disable public sign-ups, invite patientbaliana2@gmail.com,
-- and allow the deployed portfolio URL as an authentication redirect URL.
-- Keep the public anon key in supabase-config.js; never expose a service-role key.
create extension if not exists pgcrypto;

create table if not exists public.portfolio_posts (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  category text not null check (category in ('community', 'culture', 'monochrome', 'experimental')),
  recognition text not null,
  medium text not null,
  location text not null,
  image_path text not null,
  excerpt text not null,
  synopsis text not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

alter table public.portfolio_posts enable row level security;

drop policy if exists "Portfolio posts are public" on public.portfolio_posts;
create policy "Portfolio posts are public"
  on public.portfolio_posts for select
  to anon, authenticated
  using (true);

drop policy if exists "Only the administrator can publish portfolio posts" on public.portfolio_posts;
create policy "Only the administrator can publish portfolio posts"
  on public.portfolio_posts for insert
  to authenticated
  with check (lower(coalesce(auth.jwt() ->> 'email', '')) = 'patientbaliana2@gmail.com');

drop policy if exists "Only the administrator can edit portfolio posts" on public.portfolio_posts;
create policy "Only the administrator can edit portfolio posts"
  on public.portfolio_posts for update
  to authenticated
  using (lower(coalesce(auth.jwt() ->> 'email', '')) = 'patientbaliana2@gmail.com')
  with check (lower(coalesce(auth.jwt() ->> 'email', '')) = 'patientbaliana2@gmail.com');

create or replace function public.set_portfolio_post_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

drop trigger if exists set_portfolio_post_updated_at on public.portfolio_posts;
create trigger set_portfolio_post_updated_at
  before update on public.portfolio_posts
  for each row execute function public.set_portfolio_post_updated_at();

insert into storage.buckets (id, name, public)
values ('portfolio-images', 'portfolio-images', true)
on conflict (id) do update set public = true;

drop policy if exists "Portfolio images are public" on storage.objects;
create policy "Portfolio images are public"
  on storage.objects for select
  to anon, authenticated
  using (bucket_id = 'portfolio-images');

drop policy if exists "Only the administrator can upload portfolio images" on storage.objects;
create policy "Only the administrator can upload portfolio images"
  on storage.objects for insert
  to authenticated
  with check (
    bucket_id = 'portfolio-images'
    and lower(coalesce(auth.jwt() ->> 'email', '')) = 'patientbaliana2@gmail.com'
  );

drop policy if exists "Only the administrator can update portfolio images" on storage.objects;
create policy "Only the administrator can update portfolio images"
  on storage.objects for update
  to authenticated
  using (
    bucket_id = 'portfolio-images'
    and lower(coalesce(auth.jwt() ->> 'email', '')) = 'patientbaliana2@gmail.com'
  )
  with check (
    bucket_id = 'portfolio-images'
    and lower(coalesce(auth.jwt() ->> 'email', '')) = 'patientbaliana2@gmail.com'
  );

drop policy if exists "Only the administrator can delete portfolio images" on storage.objects;
create policy "Only the administrator can delete portfolio images"
  on storage.objects for delete
  to authenticated
  using (
    bucket_id = 'portfolio-images'
    and lower(coalesce(auth.jwt() ->> 'email', '')) = 'patientbaliana2@gmail.com'
  );
