-- Royal World Marketplace social features
-- Adds only two new tables. Existing app tables are not modified or deleted.

create table if not exists public.rw_product_likes (
  id uuid primary key default gen_random_uuid(),
  product_id uuid not null references public.rw_products(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  created_at timestamptz not null default now(),
  constraint rw_product_likes_product_user_unique unique (product_id, user_id)
);

create table if not exists public.rw_product_comments (
  id uuid primary key default gen_random_uuid(),
  product_id uuid not null references public.rw_products(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  comment text not null check (char_length(trim(comment)) between 1 and 2000),
  created_at timestamptz not null default now()
);

create index if not exists rw_product_likes_product_id_idx
  on public.rw_product_likes(product_id);
create index if not exists rw_product_comments_product_created_idx
  on public.rw_product_comments(product_id, created_at desc);

alter table public.rw_product_likes enable row level security;
alter table public.rw_product_comments enable row level security;

drop policy if exists "Anyone can read product likes" on public.rw_product_likes;
create policy "Anyone can read product likes"
  on public.rw_product_likes for select using (true);

drop policy if exists "Authenticated users can like products" on public.rw_product_likes;
create policy "Authenticated users can like products"
  on public.rw_product_likes for insert to authenticated
  with check (auth.uid() = user_id);

drop policy if exists "Users can remove their own product likes" on public.rw_product_likes;
create policy "Users can remove their own product likes"
  on public.rw_product_likes for delete to authenticated
  using (auth.uid() = user_id);

drop policy if exists "Anyone can read product comments" on public.rw_product_comments;
create policy "Anyone can read product comments"
  on public.rw_product_comments for select using (true);

drop policy if exists "Authenticated users can add product comments" on public.rw_product_comments;
create policy "Authenticated users can add product comments"
  on public.rw_product_comments for insert to authenticated
  with check (auth.uid() = user_id);

drop policy if exists "Users can delete their own product comments" on public.rw_product_comments;
create policy "Users can delete their own product comments"
  on public.rw_product_comments for delete to authenticated
  using (auth.uid() = user_id);

grant select on public.rw_product_likes, public.rw_product_comments to anon, authenticated;
grant insert, delete on public.rw_product_likes, public.rw_product_comments to authenticated;
