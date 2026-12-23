create or replace function private.enforce_player_profile_limit()
returns trigger
language plpgsql
security definer
set search_path=pg_catalog,public
as $$
declare v_count integer; v_exists boolean;
begin
 perform pg_advisory_xact_lock(hashtextextended(new.user_id::text, 1));
 select exists(select 1 from public.player_profiles
  where user_id=new.user_id and local_profile_id=new.local_profile_id) into v_exists;
 if not v_exists then
  select count(*) into v_count from public.player_profiles where user_id=new.user_id;
  if v_count>=3 then
   raise exception 'profile_limit_reached' using errcode='23514';
  end if;
 end if;
 return new;
end;
$$;
revoke all on function private.enforce_player_profile_limit() from public,anon,authenticated;
drop trigger if exists trg_enforce_player_profile_limit on public.player_profiles;
create trigger trg_enforce_player_profile_limit
before insert on public.player_profiles
for each row execute function private.enforce_player_profile_limit();
