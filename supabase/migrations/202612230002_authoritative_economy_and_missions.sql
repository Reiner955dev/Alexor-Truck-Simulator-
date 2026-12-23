-- ALEXOR TRUCK SIMULATOR: authoritative wallet, purchases and deliveries.
-- Requires the private API rate limiter migration to have run first.

alter table public.player_profiles alter column money set default 25000;

create table if not exists public.game_transaction_ledger (
 id uuid primary key default gen_random_uuid(),
 user_id uuid not null references auth.users(id) on delete cascade,
 profile_id uuid not null references public.player_profiles(id) on delete cascade,
 request_id uuid not null,
 action text not null,
 amount bigint not null default 0,
 result jsonb not null default '{}'::jsonb,
 created_at timestamptz not null default now(),
 unique(user_id,request_id)
);
create index if not exists idx_game_ledger_user_created on public.game_transaction_ledger(user_id,created_at desc);
alter table public.game_transaction_ledger enable row level security;
drop policy if exists game_ledger_select_own on public.game_transaction_ledger;
create policy game_ledger_select_own on public.game_transaction_ledger for select to authenticated using ((select auth.uid())=user_id);
revoke all on public.game_transaction_ledger from anon,authenticated;
grant select on public.game_transaction_ledger to authenticated;

create table if not exists public.game_missions (
 id uuid primary key default gen_random_uuid(),
 user_id uuid not null references auth.users(id) on delete cascade,
 profile_id uuid not null references public.player_profiles(id) on delete cascade,
 offer_key text not null,
 status text not null default 'active' check(status in ('active','completed','expired','cancelled')),
 started_at timestamptz not null default now(),
 completed_at timestamptz,
 reward bigint not null default 0,
 unique(id,user_id)
);
create unique index if not exists idx_one_active_mission_per_profile
 on public.game_missions(user_id,profile_id) where status='active';
create index if not exists idx_game_missions_user_started on public.game_missions(user_id,started_at desc);
alter table public.game_missions enable row level security;
drop policy if exists game_missions_select_own on public.game_missions;
create policy game_missions_select_own on public.game_missions for select to authenticated using ((select auth.uid())=user_id);
revoke all on public.game_missions from anon,authenticated;
grant select on public.game_missions to authenticated;

create or replace function public.apply_game_transaction(
 p_user_id uuid,p_profile_id uuid,p_request_id uuid,p_action text,p_payload jsonb
) returns jsonb language plpgsql security definer set search_path=pg_catalog,public as $$
declare
 p public.player_profiles%rowtype;
 c jsonb;
 balance bigint;
 cost bigint:=0;
 result_json jsonb;
 truck text;
 city text;
 driver text;
 liters numeric;
 old_result jsonb;
 mission public.game_missions%rowtype;
 offer text;
 reward_amount bigint;
 new_xp bigint;
 new_level integer;
begin
 if p_user_id is null or p_profile_id is null or p_request_id is null or jsonb_typeof(p_payload)<>'object' then
  return jsonb_build_object('ok',false,'error','invalid_request');
 end if;
 perform pg_advisory_xact_lock(hashtextextended(p_user_id::text||p_profile_id::text,0));
 select result into old_result from public.game_transaction_ledger where user_id=p_user_id and request_id=p_request_id;
 if found then return old_result||jsonb_build_object('replayed',true); end if;
 select * into p from public.player_profiles where id=p_profile_id and user_id=p_user_id for update;
 if not found then return jsonb_build_object('ok',false,'error','profile_not_found'); end if;
 balance:=p.money;
 select company_data into c from public.player_companies where profile_id=p_profile_id and user_id=p_user_id for update;
 if c is null then c:=jsonb_build_object('garages',jsonb_build_array(jsonb_build_object('city','Seattle','slots',3)),
 'owned_trucks',jsonb_build_array(coalesce(p.preferred_truck,'alexor_daycab')),'drivers','[]'::jsonb,'company_level',1); end if;

 if p_action='buy_truck' then
  truck:=p_payload->>'truck_id';
  cost:=case truck when 'long_haul' then 78000 when 'heavy_duty' then 112000 else -1 end;
  if cost<0 then return jsonb_build_object('ok',false,'error','truck_not_available'); end if;
  if exists(select 1 from public.player_vehicles where user_id=p_user_id and profile_id=p_profile_id and vehicle_key=truck) then return jsonb_build_object('ok',false,'error','truck_already_owned'); end if;
  if balance<cost then return jsonb_build_object('ok',false,'error','insufficient_funds'); end if;
  insert into public.player_vehicles(user_id,profile_id,vehicle_key,vehicle_data,is_active)
  values(p_user_id,p_profile_id,truck,jsonb_build_object('purchase_price',cost),false);
  c:=jsonb_set(c,'{owned_trucks}',coalesce(c->'owned_trucks','[]'::jsonb)||to_jsonb(truck),true);
  balance:=balance-cost;
  result_json:=jsonb_build_object('ok',true,'action',p_action,'truck_id',truck,'balance',balance);

 elsif p_action='hire_driver' then
  driver:=btrim(coalesce(p_payload->>'driver_name',''));
  cost:=5000;
  if length(driver)<2 or length(driver)>40 then return jsonb_build_object('ok',false,'error','invalid_driver_name'); end if;
  if balance<cost then return jsonb_build_object('ok',false,'error','insufficient_funds'); end if;
  c:=jsonb_set(c,'{drivers}',coalesce(c->'drivers','[]'::jsonb)||jsonb_build_array(jsonb_build_object('id',gen_random_uuid(),'name',driver,'level',1,'experience',0,'assigned_truck','','status','Disponible')),true);
  balance:=balance-cost;
  result_json:=jsonb_build_object('ok',true,'action',p_action,'balance',balance);

 elsif p_action='buy_garage' then
  city:=p_payload->>'city';
  if city not in ('Portland','Sacramento','Los Angeles','San Francisco','Las Vegas') then return jsonb_build_object('ok',false,'error','city_not_available'); end if;
  cost:=150000;
  if balance<cost then return jsonb_build_object('ok',false,'error','insufficient_funds'); end if;
  if exists(select 1 from jsonb_array_elements(coalesce(c->'garages','[]'::jsonb)) g where lower(g->>'city')=lower(city)) then return jsonb_build_object('ok',false,'error','garage_already_owned'); end if;
  c:=jsonb_set(c,'{garages}',coalesce(c->'garages','[]'::jsonb)||jsonb_build_array(jsonb_build_object('city',city,'slots',3)),true);
  balance:=balance-cost;
  result_json:=jsonb_build_object('ok',true,'action',p_action,'city',city,'balance',balance);

 elsif p_action='refuel' then
  liters:=coalesce((p_payload->>'liters')::numeric,0);
  if liters<=0 or liters>100 then return jsonb_build_object('ok',false,'error','invalid_fuel_amount'); end if;
  cost:=ceil(liters*1.2);
  if balance<cost then return jsonb_build_object('ok',false,'error','insufficient_funds'); end if;
  balance:=balance-cost;
  result_json:=jsonb_build_object('ok',true,'action',p_action,'liters',liters,'balance',balance);

 elsif p_action='start_delivery' then
  offer:=p_payload->>'offer_key';
  if offer not in ('lumber_seattle_portland','container_tacoma_olympia','materials_everett_vancouver') then return jsonb_build_object('ok',false,'error','offer_not_available'); end if;
  if exists(select 1 from public.game_missions where user_id=p_user_id and profile_id=p_profile_id and status='active') then return jsonb_build_object('ok',false,'error','mission_already_active'); end if;
  insert into public.game_missions(user_id,profile_id,offer_key) values(p_user_id,p_profile_id,offer) returning * into mission;
  result_json:=jsonb_build_object('ok',true,'action',p_action,'mission_id',mission.id,'started_at',mission.started_at);

 elsif p_action='complete_delivery' then
  if coalesce(p_payload->>'mission_id','') !~* '^[0-9a-f-]{36}$' then return jsonb_build_object('ok',false,'error','invalid_mission_id'); end if;
  select * into mission from public.game_missions where id=(p_payload->>'mission_id')::uuid and user_id=p_user_id and profile_id=p_profile_id for update;
  if not found then return jsonb_build_object('ok',false,'error','mission_not_found'); end if;
  if mission.status<>'active' then return jsonb_build_object('ok',false,'error','mission_not_active'); end if;
  if mission.started_at>now()-interval '90 seconds' then return jsonb_build_object('ok',false,'error','mission_too_fast'); end if;
  if mission.started_at<now()-interval '6 hours' then
   update public.game_missions set status='expired' where id=mission.id;
   return jsonb_build_object('ok',false,'error','mission_expired');
  end if;
  reward_amount:=case mission.offer_key when 'lumber_seattle_portland' then 1548 when 'container_tacoma_olympia' then 1902 when 'materials_everett_vancouver' then 1339 else 0 end;
  if reward_amount<=0 then return jsonb_build_object('ok',false,'error','invalid_mission_reward'); end if;
  new_xp:=coalesce(p.xp,0)+case mission.offer_key when 'lumber_seattle_portland' then 344 when 'container_tacoma_olympia' then 372 when 'materials_everett_vancouver' then 316 else 0 end;
  new_level:=greatest(1,coalesce(p.level,1));
  while new_level<50 and new_xp>=new_level*250 loop new_xp:=new_xp-new_level*250; new_level:=new_level+1; end loop;
  balance:=balance+reward_amount;
  update public.player_profiles set money=balance,xp=new_xp,level=new_level,updated_at=now() where id=p_profile_id;
  update public.game_missions set status='completed',completed_at=now(),reward=reward_amount where id=mission.id;
  result_json:=jsonb_build_object('ok',true,'action',p_action,'balance',balance,'reward',reward_amount,'xp',new_xp,'level',new_level,'mission_id',mission.id);
 else
  return jsonb_build_object('ok',false,'error','unsupported_action');
 end if;

 if p_action<>'complete_delivery' then update public.player_profiles set money=balance,updated_at=now() where id=p_profile_id; end if;
 if p_action in ('buy_truck','hire_driver','buy_garage') then
  insert into public.player_companies(user_id,profile_id,company_data,updated_at) values(p_user_id,p_profile_id,c,now())
  on conflict(user_id,profile_id) do update set company_data=excluded.company_data,updated_at=now();
  result_json:=result_json||jsonb_build_object('company',c);
 end if;
 insert into public.game_transaction_ledger(user_id,profile_id,request_id,action,amount,result)
 values(p_user_id,p_profile_id,p_request_id,p_action,case when p_action='complete_delivery' then reward_amount else cost end,result_json);
 return result_json;
end;
$$;
revoke all on function public.apply_game_transaction(uuid,uuid,uuid,text,jsonb) from public,anon,authenticated;
grant execute on function public.apply_game_transaction(uuid,uuid,uuid,text,jsonb) to service_role;
