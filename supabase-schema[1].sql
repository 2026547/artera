-- ARTÉRA MVP database setup for Supabase
-- Run this entire script in Supabase > SQL Editor.
create extension if not exists pgcrypto;

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  display_name text,
  role text not null default 'seller' check (role in ('seller','admin')),
  created_at timestamptz not null default now()
);

create table if not exists public.listings (
  id uuid primary key default gen_random_uuid(),
  seller_id uuid not null references public.profiles(id) on delete cascade,
  title text not null check (char_length(title) between 2 and 120),
  category text not null check (category in ('Fine Art','Historical Objects','Rare Books','Manuscripts','Sculptures','Decorative Arts','Photography','Collectibles')),
  creator text,
  period text,
  description text not null,
  provenance text,
  authenticity_notes text,
  price numeric(14,2) not null check (price > 0),
  currency text not null default 'EUR' check (currency in ('EUR','USD','GBP')),
  photo_url text not null,
  status text not null default 'pending' check (status in ('pending','approved','rejected','sold','withdrawn')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- Seller contact information is private by default. This view intentionally exposes only
-- an email address if the seller chooses to set public_contact_email in their profile.
alter table public.profiles add column if not exists public_contact_email text;
create or replace view public.public_seller_contacts
with (security_invoker = true) as
select id as seller_id, display_name, public_contact_email as contact_email
from public.profiles
where public_contact_email is not null and public_contact_email <> '';

alter table public.profiles enable row level security;
alter table public.listings enable row level security;

-- A user can read and update their own profile, but cannot promote themselves to admin.
drop policy if exists "profile read own" on public.profiles;
create policy "profile read own" on public.profiles for select to authenticated using (auth.uid() = id);
drop policy if exists "profile update own safe fields" on public.profiles;
create policy "profile update own safe fields" on public.profiles for update to authenticated
using (auth.uid() = id) with check (auth.uid() = id and role = 'seller');

-- Automatically create a seller profile on signup.
create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path = public
as $$
begin
  insert into public.profiles (id, display_name, role)
  values (new.id, coalesce(new.raw_user_meta_data->>'display_name',''), 'seller')
  on conflict (id) do nothing;
  return new;
end;
$$;
drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created after insert on auth.users
for each row execute procedure public.handle_new_user();

-- Public visitors can see only approved listings.
drop policy if exists "public read approved listings" on public.listings;
create policy "public read approved listings" on public.listings for select to anon, authenticated
using (status = 'approved' or seller_id = auth.uid() or exists (
  select 1 from public.profiles p where p.id = auth.uid() and p.role = 'admin'
));

-- Sellers can submit and manage their own pending/rejected/withdrawn listings.
drop policy if exists "seller insert own listing" on public.listings;
create policy "seller insert own listing" on public.listings for insert to authenticated
with check (seller_id = auth.uid() and status = 'pending');
drop policy if exists "seller update own nonapproved listing" on public.listings;
create policy "seller update own nonapproved listing" on public.listings for update to authenticated
using (seller_id = auth.uid() and status in ('pending','rejected','withdrawn'))
with check (seller_id = auth.uid() and status in ('pending','rejected','withdrawn'));
drop policy if exists "seller delete own pending listing" on public.listings;
create policy "seller delete own pending listing" on public.listings for delete to authenticated
using (seller_id = auth.uid() and status in ('pending','rejected','withdrawn'));

-- Admin can review and moderate all listings.
drop policy if exists "admin manage listings" on public.listings;
create policy "admin manage listings" on public.listings for all to authenticated
using (exists (select 1 from public.profiles p where p.id = auth.uid() and p.role = 'admin'))
with check (exists (select 1 from public.profiles p where p.id = auth.uid() and p.role = 'admin'));

-- Storage bucket for listing photos. Public read, authenticated users upload only to their own folder.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('listing-images','listing-images',true,5242880,array['image/jpeg','image/png','image/webp'])
on conflict (id) do update set public = true, file_size_limit = 5242880,
allowed_mime_types = array['image/jpeg','image/png','image/webp'];

drop policy if exists "public read listing images" on storage.objects;
create policy "public read listing images" on storage.objects for select to anon, authenticated
using (bucket_id = 'listing-images');
drop policy if exists "seller upload own listing images" on storage.objects;
create policy "seller upload own listing images" on storage.objects for insert to authenticated
with check (bucket_id = 'listing-images' and (storage.foldername(name))[1] = auth.uid()::text);
drop policy if exists "seller update own listing images" on storage.objects;
create policy "seller update own listing images" on storage.objects for update to authenticated
using (bucket_id = 'listing-images' and (storage.foldername(name))[1] = auth.uid()::text)
with check (bucket_id = 'listing-images' and (storage.foldername(name))[1] = auth.uid()::text);
drop policy if exists "seller delete own listing images" on storage.objects;
create policy "seller delete own listing images" on storage.objects for delete to authenticated
using (bucket_id = 'listing-images' and (storage.foldername(name))[1] = auth.uid()::text);

-- IMPORTANT: After creating your first account, replace USER_UUID below with its auth.users id,
-- then run this once to grant yourself admin privileges:
-- update public.profiles set role = 'admin' where id = 'USER_UUID';
