-- ROYAL WORLD: user and shop follow system
create table if not exists public.rw_user_follows (
  id uuid primary key default gen_random_uuid(),
  follower_id uuid not null references auth.users(id) on delete cascade,
  following_id uuid not null references auth.users(id) on delete cascade,
  created_at timestamptz not null default now(),
  constraint rw_user_follows_no_self check (follower_id <> following_id),
  constraint rw_user_follows_unique unique (follower_id, following_id)
);
create index if not exists rw_user_follows_following_idx on public.rw_user_follows(following_id);

create table if not exists public.rw_shop_follows (
  id uuid primary key default gen_random_uuid(),
  follower_id uuid not null references auth.users(id) on delete cascade,
  shop_id uuid not null references public.rw_shops(id) on delete cascade,
  created_at timestamptz not null default now(),
  constraint rw_shop_follows_unique unique (follower_id, shop_id)
);
create index if not exists rw_shop_follows_shop_idx on public.rw_shop_follows(shop_id);

alter table public.rw_user_follows enable row level security;
alter table public.rw_shop_follows enable row level security;

drop policy if exists "Users can view related user follows" on public.rw_user_follows;
create policy "Users can view related user follows"
on public.rw_user_follows for select to authenticated
using (follower_id = auth.uid() or following_id = auth.uid());

drop policy if exists "Users can follow as themselves" on public.rw_user_follows;
create policy "Users can follow as themselves"
on public.rw_user_follows for insert to authenticated
with check (follower_id = auth.uid() and following_id <> auth.uid());

drop policy if exists "Users can unfollow as themselves" on public.rw_user_follows;
create policy "Users can unfollow as themselves"
on public.rw_user_follows for delete to authenticated
using (follower_id = auth.uid());

drop policy if exists "Users can view shop follows" on public.rw_shop_follows;
create policy "Users can view shop follows"
on public.rw_shop_follows for select to authenticated
using (
  follower_id = auth.uid()
  or exists (select 1 from public.rw_shops s where s.id = shop_id and s.owner_id = auth.uid())
);

drop policy if exists "Users can follow shops as themselves" on public.rw_shop_follows;
create policy "Users can follow shops as themselves"
on public.rw_shop_follows for insert to authenticated
with check (follower_id = auth.uid());

drop policy if exists "Users can unfollow shops as themselves" on public.rw_shop_follows;
create policy "Users can unfollow shops as themselves"
on public.rw_shop_follows for delete to authenticated
using (follower_id = auth.uid());
