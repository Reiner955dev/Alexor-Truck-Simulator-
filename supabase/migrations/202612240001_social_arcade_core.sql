-- Social Arcade: initial application schema
-- Apply only to the dedicated Social Arcade Supabase project.
-- This migration intentionally does not modify authentication providers or storage buckets.

create extension if not exists pgcrypto;

create table if not exists public.sa_profiles (
  user_id uuid primary key references auth.users(id) on delete cascade,
  username text unique,
  display_name text not null default 'Jugador',
  bio text not null default '',
  avatar_path text,
  is_private boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint sa_username_format check (username is null or username ~ '^[a-zA-Z0-9_]{3,24}$'),
  constraint sa_bio_length check (char_length(bio) <= 160),
  constraint sa_display_name_length check (char_length(display_name) between 1 and 40)
);

-- Enforce the same handle rules in the database, not only in the Android form.
-- Handles are lowercase and case-insensitively unique across all clients.
alter table public.sa_profiles
  drop constraint if exists sa_username_format;
alter table public.sa_profiles
  add constraint sa_username_format
  check (username is null or username ~ '^[a-z0-9_]{3,20} (
  id uuid primary key default gen_random_uuid(),
  author_id uuid not null references public.sa_profiles(user_id) on delete cascade,
  post_type text not null check (post_type in ('video','image','text')),
  caption text not null default '',
  media_path text,
  visibility text not null default 'public' check (visibility in ('public','followers','private')),
  moderation_status text not null default 'pending' check (moderation_status in ('pending','approved','hidden','removed')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint sa_caption_length check (char_length(caption) <= 2200),
  constraint sa_media_required check (
    (post_type = 'text' and media_path is null) or
    (post_type in ('video','image') and media_path is not null)
  )
);

create index if not exists sa_posts_feed_idx
  on public.sa_posts (created_at desc)
  where moderation_status = 'approved' and visibility = 'public';

create index if not exists sa_posts_author_idx
  on public.sa_posts (author_id, created_at desc);

create table if not exists public.sa_follows (
  follower_id uuid not null references public.sa_profiles(user_id) on delete cascade,
  followed_id uuid not null references public.sa_profiles(user_id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (follower_id, followed_id),
  constraint sa_no_self_follow check (follower_id <> followed_id)
);

create table if not exists public.sa_coin_reactions (
  user_id uuid not null references public.sa_profiles(user_id) on delete cascade,
  post_id uuid not null references public.sa_posts(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (user_id, post_id)
);

create table if not exists public.sa_comments (
  id uuid primary key default gen_random_uuid(),
  post_id uuid not null references public.sa_posts(id) on delete cascade,
  author_id uuid not null references public.sa_profiles(user_id) on delete cascade,
  parent_comment_id uuid references public.sa_comments(id) on delete cascade,
  body text not null,
  moderation_status text not null default 'pending' check (moderation_status in ('pending','approved','hidden','removed')),
  created_at timestamptz not null default now(),
  constraint sa_comment_length check (char_length(body) between 1 and 1000)
);

create index if not exists sa_comments_post_idx
  on public.sa_comments (post_id, created_at asc)
  where moderation_status = 'approved';

create table if not exists public.sa_blocks (
  blocker_id uuid not null references public.sa_profiles(user_id) on delete cascade,
  blocked_id uuid not null references public.sa_profiles(user_id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (blocker_id, blocked_id),
  constraint sa_no_self_block check (blocker_id <> blocked_id)
);

create table if not exists public.sa_reports (
  id uuid primary key default gen_random_uuid(),
  reporter_id uuid not null references public.sa_profiles(user_id) on delete cascade,
  target_type text not null check (target_type in ('profile','post','comment')),
  target_id uuid not null,
  reason text not null check (reason in ('spam','harassment','inappropriate','impersonation','other')),
  details text not null default '',
  review_status text not null default 'open' check (review_status in ('open','reviewing','resolved','dismissed')),
  created_at timestamptz not null default now(),
  constraint sa_report_details_length check (char_length(details) <= 1000)
);

create index if not exists sa_reports_review_idx
  on public.sa_reports (review_status, created_at asc);

alter table public.sa_profiles enable row level security;
alter table public.sa_posts enable row level security;
alter table public.sa_follows enable row level security;
alter table public.sa_coin_reactions enable row level security;
alter table public.sa_comments enable row level security;
alter table public.sa_blocks enable row level security;
alter table public.sa_reports enable row level security;

-- Profiles: public fields are readable; users can only create/update their own profile.
drop policy if exists "sa_profiles_read" on public.sa_profiles;
create policy "sa_profiles_read" on public.sa_profiles
  for select to authenticated using (
    user_id = auth.uid()
    or is_private = false
    or exists (
      select 1 from public.sa_follows f
      where f.follower_id = auth.uid()
        and f.followed_id = sa_profiles.user_id
    )
  );

drop policy if exists "sa_profiles_insert_own" on public.sa_profiles;
create policy "sa_profiles_insert_own" on public.sa_profiles
  for insert to authenticated with check (auth.uid() = user_id);

drop policy if exists "sa_profiles_update_own" on public.sa_profiles;
create policy "sa_profiles_update_own" on public.sa_profiles
  for update to authenticated using (auth.uid() = user_id) with check (auth.uid() = user_id);

-- Posts: users can manage their own posts; public feed only exposes approved public posts.
drop policy if exists "sa_posts_read_public_or_own" on public.sa_posts;
create policy "sa_posts_read_public_or_own" on public.sa_posts
  for select to authenticated using (
    author_id = auth.uid()
    or (
      moderation_status = 'approved'
      and (
        (
          visibility = 'public'
          and exists (
            select 1 from public.sa_profiles p
            where p.user_id = sa_posts.author_id
              and p.is_private = false
          )
        )
        or (
          visibility = 'followers'
          and exists (
            select 1 from public.sa_follows f
            where f.follower_id = auth.uid()
              and f.followed_id = sa_posts.author_id
          )
        )
      )
    )
  );

drop policy if exists "sa_posts_insert_own" on public.sa_posts;
create policy "sa_posts_insert_own" on public.sa_posts
  for insert to authenticated with check (author_id = auth.uid());

drop policy if exists "sa_posts_update_own" on public.sa_posts;
create policy "sa_posts_update_own" on public.sa_posts
  for update to authenticated using (author_id = auth.uid()) with check (author_id = auth.uid());

drop policy if exists "sa_posts_delete_own" on public.sa_posts;
create policy "sa_posts_delete_own" on public.sa_posts
  for delete to authenticated using (author_id = auth.uid());

-- Follow graph is visible to authenticated users; users only manage their own follows.
drop policy if exists "sa_follows_read" on public.sa_follows;
create policy "sa_follows_read" on public.sa_follows
  for select to authenticated using (true);

drop policy if exists "sa_follows_insert_own" on public.sa_follows;
create policy "sa_follows_insert_own" on public.sa_follows
  for insert to authenticated with check (follower_id = auth.uid());

drop policy if exists "sa_follows_delete_own" on public.sa_follows;
create policy "sa_follows_delete_own" on public.sa_follows
  for delete to authenticated using (follower_id = auth.uid());

-- Coin is a reaction only, not money or a purchasable balance.
drop policy if exists "sa_coin_read" on public.sa_coin_reactions;
create policy "sa_coin_read" on public.sa_coin_reactions
  for select to authenticated using (true);

drop policy if exists "sa_coin_insert_own" on public.sa_coin_reactions;
create policy "sa_coin_insert_own" on public.sa_coin_reactions
  for insert to authenticated with check (user_id = auth.uid());

drop policy if exists "sa_coin_delete_own" on public.sa_coin_reactions;
create policy "sa_coin_delete_own" on public.sa_coin_reactions
  for delete to authenticated using (user_id = auth.uid());

-- Comments: authors manage their own; approved comments are readable.
drop policy if exists "sa_comments_read_approved_or_own" on public.sa_comments;
create policy "sa_comments_read_approved_or_own" on public.sa_comments
  for select to authenticated using (
    author_id = auth.uid()
    or (
      moderation_status = 'approved'
      and exists (
        select 1 from public.sa_posts p
        where p.id = sa_comments.post_id
      )
    )
  );

drop policy if exists "sa_comments_insert_own" on public.sa_comments;
create policy "sa_comments_insert_own" on public.sa_comments
  for insert to authenticated with check (
    author_id = auth.uid()
    and exists (
      select 1 from public.sa_posts p
      where p.id = sa_comments.post_id
    )
  );

drop policy if exists "sa_comments_update_own" on public.sa_comments;
create policy "sa_comments_update_own" on public.sa_comments
  for update to authenticated using (author_id = auth.uid()) with check (author_id = auth.uid());

drop policy if exists "sa_comments_delete_own" on public.sa_comments;
create policy "sa_comments_delete_own" on public.sa_comments
  for delete to authenticated using (author_id = auth.uid());

-- Block lists are private to the blocker.
drop policy if exists "sa_blocks_read_own" on public.sa_blocks;
create policy "sa_blocks_read_own" on public.sa_blocks
  for select to authenticated using (blocker_id = auth.uid());

drop policy if exists "sa_blocks_insert_own" on public.sa_blocks;
create policy "sa_blocks_insert_own" on public.sa_blocks
  for insert to authenticated with check (blocker_id = auth.uid());

drop policy if exists "sa_blocks_delete_own" on public.sa_blocks;
create policy "sa_blocks_delete_own" on public.sa_blocks
  for delete to authenticated using (blocker_id = auth.uid());

-- Reports are private to the reporter. Staff review must use a separately secured role.
drop policy if exists "sa_reports_read_own" on public.sa_reports;
create policy "sa_reports_read_own" on public.sa_reports
  for select to authenticated using (reporter_id = auth.uid());

drop policy if exists "sa_reports_insert_own" on public.sa_reports;
create policy "sa_reports_insert_own" on public.sa_reports
  for insert to authenticated with check (reporter_id = auth.uid());

grant select on public.sa_profiles to authenticated;
grant insert (user_id, username, display_name, bio, avatar_path, is_private) on public.sa_profiles to authenticated;
grant update (username, display_name, bio, avatar_path, is_private, updated_at) on public.sa_profiles to authenticated;

grant select, delete on public.sa_posts to authenticated;
grant insert (author_id, post_type, caption, media_path, visibility) on public.sa_posts to authenticated;
grant update (caption, media_path, visibility, updated_at) on public.sa_posts to authenticated;

grant select, insert, delete on public.sa_follows to authenticated;
grant select, insert, delete on public.sa_coin_reactions to authenticated;

grant select, delete on public.sa_comments to authenticated;
grant insert (post_id, author_id, parent_comment_id, body) on public.sa_comments to authenticated;
grant update (body) on public.sa_comments to authenticated;

grant select, insert, delete on public.sa_blocks to authenticated;
grant select, insert on public.sa_reports to authenticated;
);

create unique index if not exists sa_profiles_username_lower_uidx
  on public.sa_profiles (lower(username))
  where username is not null;

-- Keep the privileged trigger function outside the exposed public API schema.
create schema if not exists private;

-- Automatically create a minimal profile for every new authenticated account.
-- The user chooses a unique username during onboarding.
create or replace function private.sa_handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $sa$
begin
  insert into public.sa_profiles (user_id, display_name)
  values (
    new.id,
    coalesce(nullif(left(trim(new.raw_user_meta_data ->> 'display_name'), 40), ''), 'Jugador')
  )
  on conflict (user_id) do nothing;
  return new;
end;
$sa$;

revoke all on function private.sa_handle_new_user() from public, anon, authenticated;

drop trigger if exists sa_auth_user_created on auth.users;
create trigger sa_auth_user_created
  after insert on auth.users
  for each row execute procedure private.sa_handle_new_user();

create table if not exists public.sa_posts (
  id uuid primary key default gen_random_uuid(),
  author_id uuid not null references public.sa_profiles(user_id) on delete cascade,
  post_type text not null check (post_type in ('video','image','text')),
  caption text not null default '',
  media_path text,
  visibility text not null default 'public' check (visibility in ('public','followers','private')),
  moderation_status text not null default 'pending' check (moderation_status in ('pending','approved','hidden','removed')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint sa_caption_length check (char_length(caption) <= 2200),
  constraint sa_media_required check (
    (post_type = 'text' and media_path is null) or
    (post_type in ('video','image') and media_path is not null)
  )
);

create index if not exists sa_posts_feed_idx
  on public.sa_posts (created_at desc)
  where moderation_status = 'approved' and visibility = 'public';

create index if not exists sa_posts_author_idx
  on public.sa_posts (author_id, created_at desc);

create table if not exists public.sa_follows (
  follower_id uuid not null references public.sa_profiles(user_id) on delete cascade,
  followed_id uuid not null references public.sa_profiles(user_id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (follower_id, followed_id),
  constraint sa_no_self_follow check (follower_id <> followed_id)
);

create table if not exists public.sa_coin_reactions (
  user_id uuid not null references public.sa_profiles(user_id) on delete cascade,
  post_id uuid not null references public.sa_posts(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (user_id, post_id)
);

create table if not exists public.sa_comments (
  id uuid primary key default gen_random_uuid(),
  post_id uuid not null references public.sa_posts(id) on delete cascade,
  author_id uuid not null references public.sa_profiles(user_id) on delete cascade,
  parent_comment_id uuid references public.sa_comments(id) on delete cascade,
  body text not null,
  moderation_status text not null default 'pending' check (moderation_status in ('pending','approved','hidden','removed')),
  created_at timestamptz not null default now(),
  constraint sa_comment_length check (char_length(body) between 1 and 1000)
);

create index if not exists sa_comments_post_idx
  on public.sa_comments (post_id, created_at asc)
  where moderation_status = 'approved';

create table if not exists public.sa_blocks (
  blocker_id uuid not null references public.sa_profiles(user_id) on delete cascade,
  blocked_id uuid not null references public.sa_profiles(user_id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (blocker_id, blocked_id),
  constraint sa_no_self_block check (blocker_id <> blocked_id)
);

create table if not exists public.sa_reports (
  id uuid primary key default gen_random_uuid(),
  reporter_id uuid not null references public.sa_profiles(user_id) on delete cascade,
  target_type text not null check (target_type in ('profile','post','comment')),
  target_id uuid not null,
  reason text not null check (reason in ('spam','harassment','inappropriate','impersonation','other')),
  details text not null default '',
  review_status text not null default 'open' check (review_status in ('open','reviewing','resolved','dismissed')),
  created_at timestamptz not null default now(),
  constraint sa_report_details_length check (char_length(details) <= 1000)
);

create index if not exists sa_reports_review_idx
  on public.sa_reports (review_status, created_at asc);

alter table public.sa_profiles enable row level security;
alter table public.sa_posts enable row level security;
alter table public.sa_follows enable row level security;
alter table public.sa_coin_reactions enable row level security;
alter table public.sa_comments enable row level security;
alter table public.sa_blocks enable row level security;
alter table public.sa_reports enable row level security;

-- Profiles: public fields are readable; users can only create/update their own profile.
drop policy if exists "sa_profiles_read" on public.sa_profiles;
create policy "sa_profiles_read" on public.sa_profiles
  for select to authenticated using (true);

drop policy if exists "sa_profiles_insert_own" on public.sa_profiles;
create policy "sa_profiles_insert_own" on public.sa_profiles
  for insert to authenticated with check (auth.uid() = user_id);

drop policy if exists "sa_profiles_update_own" on public.sa_profiles;
create policy "sa_profiles_update_own" on public.sa_profiles
  for update to authenticated using (auth.uid() = user_id) with check (auth.uid() = user_id);

-- Posts: users can manage their own posts; public feed only exposes approved public posts.
drop policy if exists "sa_posts_read_public_or_own" on public.sa_posts;
create policy "sa_posts_read_public_or_own" on public.sa_posts
  for select to authenticated using (
    author_id = auth.uid() or
    (visibility = 'public' and moderation_status = 'approved')
  );

drop policy if exists "sa_posts_insert_own" on public.sa_posts;
create policy "sa_posts_insert_own" on public.sa_posts
  for insert to authenticated with check (author_id = auth.uid());

drop policy if exists "sa_posts_update_own" on public.sa_posts;
create policy "sa_posts_update_own" on public.sa_posts
  for update to authenticated using (author_id = auth.uid()) with check (author_id = auth.uid());

drop policy if exists "sa_posts_delete_own" on public.sa_posts;
create policy "sa_posts_delete_own" on public.sa_posts
  for delete to authenticated using (author_id = auth.uid());

-- Follow graph is visible to authenticated users; users only manage their own follows.
drop policy if exists "sa_follows_read" on public.sa_follows;
create policy "sa_follows_read" on public.sa_follows
  for select to authenticated using (true);

drop policy if exists "sa_follows_insert_own" on public.sa_follows;
create policy "sa_follows_insert_own" on public.sa_follows
  for insert to authenticated with check (follower_id = auth.uid());

drop policy if exists "sa_follows_delete_own" on public.sa_follows;
create policy "sa_follows_delete_own" on public.sa_follows
  for delete to authenticated using (follower_id = auth.uid());

-- Coin is a reaction only, not money or a purchasable balance.
drop policy if exists "sa_coin_read" on public.sa_coin_reactions;
create policy "sa_coin_read" on public.sa_coin_reactions
  for select to authenticated using (true);

drop policy if exists "sa_coin_insert_own" on public.sa_coin_reactions;
create policy "sa_coin_insert_own" on public.sa_coin_reactions
  for insert to authenticated with check (user_id = auth.uid());

drop policy if exists "sa_coin_delete_own" on public.sa_coin_reactions;
create policy "sa_coin_delete_own" on public.sa_coin_reactions
  for delete to authenticated using (user_id = auth.uid());

-- Comments: authors manage their own; approved comments are readable.
drop policy if exists "sa_comments_read_approved_or_own" on public.sa_comments;
create policy "sa_comments_read_approved_or_own" on public.sa_comments
  for select to authenticated using (
    author_id = auth.uid() or moderation_status = 'approved'
  );

drop policy if exists "sa_comments_insert_own" on public.sa_comments;
create policy "sa_comments_insert_own" on public.sa_comments
  for insert to authenticated with check (author_id = auth.uid());

drop policy if exists "sa_comments_update_own" on public.sa_comments;
create policy "sa_comments_update_own" on public.sa_comments
  for update to authenticated using (author_id = auth.uid()) with check (author_id = auth.uid());

drop policy if exists "sa_comments_delete_own" on public.sa_comments;
create policy "sa_comments_delete_own" on public.sa_comments
  for delete to authenticated using (author_id = auth.uid());

-- Block lists are private to the blocker.
drop policy if exists "sa_blocks_read_own" on public.sa_blocks;
create policy "sa_blocks_read_own" on public.sa_blocks
  for select to authenticated using (blocker_id = auth.uid());

drop policy if exists "sa_blocks_insert_own" on public.sa_blocks;
create policy "sa_blocks_insert_own" on public.sa_blocks
  for insert to authenticated with check (blocker_id = auth.uid());

drop policy if exists "sa_blocks_delete_own" on public.sa_blocks;
create policy "sa_blocks_delete_own" on public.sa_blocks
  for delete to authenticated using (blocker_id = auth.uid());

-- Reports are private to the reporter. Staff review must use a separately secured role.
drop policy if exists "sa_reports_read_own" on public.sa_reports;
create policy "sa_reports_read_own" on public.sa_reports
  for select to authenticated using (reporter_id = auth.uid());

drop policy if exists "sa_reports_insert_own" on public.sa_reports;
create policy "sa_reports_insert_own" on public.sa_reports
  for insert to authenticated with check (reporter_id = auth.uid());

grant select on public.sa_profiles to authenticated;
grant insert (user_id, username, display_name, bio, avatar_path, is_private) on public.sa_profiles to authenticated;
grant update (username, display_name, bio, avatar_path, is_private, updated_at) on public.sa_profiles to authenticated;

grant select, delete on public.sa_posts to authenticated;
grant insert (author_id, post_type, caption, media_path, visibility) on public.sa_posts to authenticated;
grant update (caption, media_path, visibility, updated_at) on public.sa_posts to authenticated;

grant select, insert, delete on public.sa_follows to authenticated;
grant select, insert, delete on public.sa_coin_reactions to authenticated;

grant select, delete on public.sa_comments to authenticated;
grant insert (post_id, author_id, parent_comment_id, body) on public.sa_comments to authenticated;
grant update (body) on public.sa_comments to authenticated;

grant select, insert, delete on public.sa_blocks to authenticated;
grant select, insert on public.sa_reports to authenticated;
