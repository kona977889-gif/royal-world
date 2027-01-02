-- ROYAL WORLD: Admin-only manual Units credit
-- Run this file in Supabase Dashboard > SQL Editor.
-- Admin identity is checked server-side from the authenticated JWT email.

create table if not exists public.rw_unit_admin_logs (
  id bigint generated always as identity primary key,
  admin_user_id uuid not null,
  target_user_id uuid not null,
  units bigint not null check (units > 0),
  note text,
  created_at timestamptz not null default now()
);

alter table public.rw_unit_admin_logs enable row level security;
revoke all on public.rw_unit_admin_logs from anon, authenticated;

create or replace function public.rw_admin_add_units(
  p_user_id uuid,
  p_units bigint,
  p_note text default null
)
returns jsonb
language plpgsql
security definer
set search_path = public, auth
as $$
declare
  v_admin_id uuid;
  v_balance numeric;
begin
  v_admin_id := auth.uid();

  if v_admin_id is null
     or lower(coalesce(auth.jwt() ->> 'email', '')) <> 'kona977889@gmail.com' then
    raise exception 'ဤလုပ်ဆောင်ချက်ကို Admin သာ အသုံးပြုနိုင်ပါသည်။';
  end if;

  if p_user_id is null or p_units is null or p_units <= 0 then
    raise exception 'အသုံးပြုသူနှင့် Units အရေအတွက် မှန်ကန်စွာထည့်ပါ။';
  end if;

  if not exists (select 1 from auth.users where id = p_user_id) then
    raise exception 'အသုံးပြုသူအကောင့် မတွေ့ပါ။';
  end if;

  insert into public.rw_wallets (user_id, balance)
  values (p_user_id, p_units)
  on conflict (user_id)
  do update set balance = coalesce(public.rw_wallets.balance, 0) + excluded.balance
  returning balance into v_balance;

  insert into public.rw_unit_admin_logs
    (admin_user_id, target_user_id, units, note)
  values
    (v_admin_id, p_user_id, p_units, nullif(trim(p_note), ''));

  return jsonb_build_object(
    'success', true,
    'user_id', p_user_id,
    'units_added', p_units,
    'new_balance', v_balance
  );
end;
$$;

revoke all on function public.rw_admin_add_units(uuid, bigint, text) from public, anon;
grant execute on function public.rw_admin_add_units(uuid, bigint, text) to authenticated;
