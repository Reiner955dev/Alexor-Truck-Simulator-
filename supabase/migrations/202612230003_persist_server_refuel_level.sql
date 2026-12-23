-- Persist fuel level only from server-approved ledger refuel transactions.
create or replace function private.apply_refuel_fuel_level()
returns trigger
language plpgsql
security definer
set search_path=pg_catalog,public
as $$
declare v_liters numeric;
begin
 if new.action='refuel' then
  v_liters:=coalesce((new.result->>'liters')::numeric,0);
  if v_liters>0 and v_liters<=100 then
   update public.player_profiles
   set fuel_level=least(100,fuel_level+v_liters),updated_at=now()
   where id=new.profile_id and user_id=new.user_id;
  end if;
 end if;
 return new;
end;
$$;
revoke all on function private.apply_refuel_fuel_level() from public,anon,authenticated;
drop trigger if exists trg_ledger_apply_refuel on public.game_transaction_ledger;
create trigger trg_ledger_apply_refuel after insert on public.game_transaction_ledger
for each row execute function private.apply_refuel_fuel_level();
