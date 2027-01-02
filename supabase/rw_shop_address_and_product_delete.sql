-- ROYAL WORLD: shop address and owner product deletion
-- Run once in Supabase Dashboard > SQL Editor.
-- This is additive and does not delete existing accounts, shops, or products.

alter table public.rw_shops
  add column if not exists address text;

comment on column public.rw_shops.address is
  'Full street and ward address entered by the shop owner and displayed on the shop page';

create policy "rw_products_owner_delete_20270102"
on public.rw_products
for delete
to authenticated
using (owner_id = auth.uid());
