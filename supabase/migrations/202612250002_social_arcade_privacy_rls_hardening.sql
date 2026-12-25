-- Restrict relationship and reaction visibility, and fail closed for private follows.
-- Follow requests/approval are not implemented yet, so direct follows to private profiles are denied.

drop policy if exists "sa_follows_read" on public.sa_follows;
create policy "sa_follows_read_own_relationships" on public.sa_follows
  for select to authenticated
  using (
    follower_id = (select auth.uid())
    or followed_id = (select auth.uid())
  );

drop policy if exists "sa_coin_read" on public.sa_coin_reactions;
create policy "sa_coin_read_visible_posts_or_own" on public.sa_coin_reactions
  for select to authenticated
  using (
    user_id = (select auth.uid())
    or exists (
      select 1
      from public.sa_posts p
      where p.id = sa_coin_reactions.post_id
    )
  );

create or replace function public.sa_prevent_unapproved_private_follow()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if exists (
    select 1
    from public.sa_profiles p
    where p.user_id = new.followed_id
      and p.is_private = true
  ) then
    raise exception 'Private profile follow requests are not enabled yet'
      using errcode = '42501';
  end if;
  return new;
end;
$$;

revoke all on function public.sa_prevent_unapproved_private_follow() from public, anon, authenticated;

drop trigger if exists sa_prevent_unapproved_private_follow on public.sa_follows;
create trigger sa_prevent_unapproved_private_follow
  before insert or update of followed_id on public.sa_follows
  for each row
  execute function public.sa_prevent_unapproved_private_follow();
