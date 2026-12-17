-- 사진 탭: 모임(엠티, 정모)별 사진 앨범
-- 사진 파일은 기존 bw-photos 버킷의 gallery/ 폴더에 올라가요.
-- 누구나 볼 수 있고, 올리기와 지우기는 관리자만 할 수 있어요.

create table if not exists public.bw_photos (
  id          uuid primary key default gen_random_uuid(),
  event_id    uuid references public.bw_events (id) on delete set null,
  url         text not null,
  thumb_url   text,
  path        text,
  thumb_path  text,
  caption     text,
  created_at  timestamptz not null default now()
);

create index if not exists bw_photos_event_idx on public.bw_photos (event_id, created_at);

alter table public.bw_photos enable row level security;

drop policy if exists "anyone can read" on public.bw_photos;
drop policy if exists "admins insert" on public.bw_photos;
drop policy if exists "admins update" on public.bw_photos;
drop policy if exists "admins delete" on public.bw_photos;

create policy "anyone can read" on public.bw_photos
  for select to anon, authenticated using (true);
create policy "admins insert" on public.bw_photos
  for insert to authenticated with check ((select public.bw_is_admin()));
create policy "admins update" on public.bw_photos
  for update to authenticated using ((select public.bw_is_admin())) with check ((select public.bw_is_admin()));
create policy "admins delete" on public.bw_photos
  for delete to authenticated using ((select public.bw_is_admin()));

grant select on public.bw_photos to anon, authenticated;
grant insert, update, delete on public.bw_photos to authenticated;
