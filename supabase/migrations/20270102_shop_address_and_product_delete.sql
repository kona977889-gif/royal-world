-- ROYAL WORLD: shop address and owner product deletion
-- Safe additive migration: preserves all existing shop and product records.
alter table public.rw_shops
  add column if not exists address text;

comment on column public.rw_shops.address is
  'Full street and ward address entered by the shop owner and displayed on the shop page';

-- Allow each authenticated shop owner to delete only their own products.
-- This policy is additive and does not remove or replace existing policies.
create policy "rw_products_owner_delete_20270102"
on public.rw_products
for delete
to authenticated
using (owner_id = auth.uid());
