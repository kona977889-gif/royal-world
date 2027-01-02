-- ROYAL WORLD: shop location field
-- Run this in Supabase SQL Editor.
alter table public.rw_shops
add column if not exists location text;

comment on column public.rw_shops.location is
'Shop location entered by the shop owner and displayed in the marketplace';
