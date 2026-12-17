-- 용기의 운동방(BRAVE WORKOUT) 기본 구조
-- 누구나 읽을 수 있고, bw_admins 에 등록된 계정만 쓸 수 있어요.

create table public.bw_members (
  id uuid primary key default gen_random_uuid(),
  nick text not null,
  name text,
  area text,
  mbti text,
  ig text,
  intro text,
  photo_url text,
  status text not null default 'active' check (status in ('active', 'former')),
  sort integer not null default 0,
  created_at timestamptz not null default now()
);

create table public.bw_notices (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  body text,
  notice_date date not null default current_date,
  pinned boolean not null default false,
  created_at timestamptz not null default now()
);

create table public.bw_events (
  id uuid primary key default gen_random_uuid(),
  event_date date,               -- 비어 있으면 '예정'
  name text not null,
  place text,
  attendees text,                -- 예: '리암 외 6명' 또는 '리암, 고기, 수롱'
  created_at timestamptz not null default now()
);

create table public.bw_rules (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  body text,
  sort integer not null default 0,
  created_at timestamptz not null default now()
);

create table public.bw_staff (
  id uuid primary key default gen_random_uuid(),
  role text not null,
  nick text not null,
  sort integer not null default 0,
  created_at timestamptz not null default now()
);

create table public.bw_settings (
  key text primary key,
  value text
);

-- 관리자 목록: Supabase Auth 사용자 중 여기에 있는 사람만 쓸 수 있어요.
create table public.bw_admins (
  user_id uuid primary key references auth.users (id) on delete cascade,
  created_at timestamptz not null default now()
);

-- 지금 로그인한 사람이 관리자인지 (호출한 사람 권한으로 실행)
create or replace function public.bw_is_admin()
returns boolean
language sql
stable
security invoker
set search_path = ''
as $$
  select exists (
    select 1 from public.bw_admins a where a.user_id = (select auth.uid())
  );
$$;

-- RLS
alter table public.bw_members  enable row level security;
alter table public.bw_notices  enable row level security;
alter table public.bw_events   enable row level security;
alter table public.bw_rules    enable row level security;
alter table public.bw_staff    enable row level security;
alter table public.bw_settings enable row level security;
alter table public.bw_admins   enable row level security;

-- 관리자는 자기 행만 볼 수 있음 (bw_is_admin 이 이걸로 확인)
create policy "admins read own row" on public.bw_admins
  for select to authenticated
  using (user_id = (select auth.uid()));

-- 내용 표: 누구나 읽기, 관리자만 쓰기
do $$
declare t text;
begin
  foreach t in array array['bw_members','bw_notices','bw_events','bw_rules','bw_staff','bw_settings'] loop
    execute format('create policy "anyone can read" on public.%I for select to anon, authenticated using (true)', t);
    execute format('create policy "admins insert" on public.%I for insert to authenticated with check ((select public.bw_is_admin()))', t);
    execute format('create policy "admins update" on public.%I for update to authenticated using ((select public.bw_is_admin())) with check ((select public.bw_is_admin()))', t);
    execute format('create policy "admins delete" on public.%I for delete to authenticated using ((select public.bw_is_admin()))', t);
  end loop;
end $$;

-- Data API 접근 권한 (행 단위 제한은 위 RLS가 함)
grant select on public.bw_members, public.bw_notices, public.bw_events, public.bw_rules, public.bw_staff, public.bw_settings to anon, authenticated;
grant insert, update, delete on public.bw_members, public.bw_notices, public.bw_events, public.bw_rules, public.bw_staff, public.bw_settings to authenticated;
grant select on public.bw_admins to authenticated;
grant execute on function public.bw_is_admin() to anon, authenticated;

create index bw_members_sort_idx on public.bw_members (status, sort);
create index bw_rules_sort_idx on public.bw_rules (sort);

-- 멤버 사진 저장소: 누구나 보기, 관리자만 올리기/바꾸기/지우기
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('bw-photos', 'bw-photos', true, 5242880, array['image/jpeg','image/png','image/webp'])
on conflict (id) do nothing;

create policy "bw admins read photos" on storage.objects
  for select to authenticated
  using (bucket_id = 'bw-photos' and (select public.bw_is_admin()));
create policy "bw admins upload photos" on storage.objects
  for insert to authenticated
  with check (bucket_id = 'bw-photos' and (select public.bw_is_admin()));
create policy "bw admins update photos" on storage.objects
  for update to authenticated
  using (bucket_id = 'bw-photos' and (select public.bw_is_admin()))
  with check (bucket_id = 'bw-photos' and (select public.bw_is_admin()));
create policy "bw admins delete photos" on storage.objects
  for delete to authenticated
  using (bucket_id = 'bw-photos' and (select public.bw_is_admin()));
