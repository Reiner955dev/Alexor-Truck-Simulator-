create schema if not exists private;

create table if not exists private.api_rate_limits (
  user_id uuid not null,
  bucket text not null,
  window_started_at timestamptz not null default now(),
  request_count integer not null default 0,
  primary key (user_id, bucket)
);

revoke all on schema private from public, anon, authenticated;
revoke all on table private.api_rate_limits from public, anon, authenticated;

create or replace function private.consume_api_rate_limit(
  p_user_id uuid, p_bucket text, p_max_requests integer default 60,
  p_window_seconds integer default 60
) returns boolean
language plpgsql security definer
set search_path = pg_catalog, private
as $$
declare v_count integer;
begin
  if p_user_id is null or p_bucket is null or length(p_bucket) > 64
     or p_max_requests < 1 or p_window_seconds < 1 then return false; end if;
  insert into private.api_rate_limits(user_id,bucket,window_started_at,request_count)
  values (p_user_id,p_bucket,now(),1)
  on conflict (user_id,bucket) do update set
    window_started_at = case when private.api_rate_limits.window_started_at <= now() - make_interval(secs => p_window_seconds) then now() else private.api_rate_limits.window_started_at end,
    request_count = case when private.api_rate_limits.window_started_at <= now() - make_interval(secs => p_window_seconds) then 1 else private.api_rate_limits.request_count + 1 end
  returning request_count into v_count;
  return v_count <= p_max_requests;
end;
$$;
revoke all on function private.consume_api_rate_limit(uuid,text,integer,integer) from public,anon,authenticated;
grant execute on function private.consume_api_rate_limit(uuid,text,integer,integer) to service_role;

create or replace function public.consume_api_rate_limit(
  p_user_id uuid, p_bucket text, p_max_requests integer default 60,
  p_window_seconds integer default 60
) returns boolean
language sql security definer
set search_path = pg_catalog, private
as $$ select private.consume_api_rate_limit(p_user_id,p_bucket,p_max_requests,p_window_seconds); $$;
revoke all on function public.consume_api_rate_limit(uuid,text,integer,integer) from public,anon,authenticated;
grant execute on function public.consume_api_rate_limit(uuid,text,integer,integer) to service_role;
