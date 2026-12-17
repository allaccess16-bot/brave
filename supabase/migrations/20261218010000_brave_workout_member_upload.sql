-- 멤버도 사진 올리기: 업로드 코드(공용 업로드 계정의 비밀번호)를 아는 사람만
-- 먼저 …_brave_workout_gallery.sql 을 실행한 뒤에 실행해요.
-- 업로드 계정은 사진 추가만 할 수 있어요. 지우기와 다른 내용 수정은 관리자만 해요.

-- 업로드할 수 있는 계정 목록 (공용 업로드 계정 하나를 넣어요)
create table if not exists public.bw_uploaders (
  user_id uuid primary key references auth.users (id) on delete cascade
);
alter table public.bw_uploaders enable row level security;
drop policy if exists "uploaders read own row" on public.bw_uploaders;
create policy "uploaders read own row" on public.bw_uploaders
  for select to authenticated
  using (user_id = (select auth.uid()));
grant select on public.bw_uploaders to authenticated;

create or replace function public.bw_can_upload()
returns boolean
language sql
stable
security invoker
set search_path = ''
as $$
  select public.bw_is_admin()
      or exists (select 1 from public.bw_uploaders u where u.user_id = (select auth.uid()));
$$;
grant execute on function public.bw_can_upload() to anon, authenticated;

-- 누가 올렸는지
alter table public.bw_photos add column if not exists uploader text;
alter table public.bw_photos add column if not exists uploaded_by uuid default auth.uid();

-- 사진 추가: 관리자 또는 업로드 계정
drop policy if exists "admins insert" on public.bw_photos;
drop policy if exists "uploaders insert" on public.bw_photos;
create policy "uploaders insert" on public.bw_photos
  for insert to authenticated
  with check ((select public.bw_can_upload()));

-- 사진 파일: 업로드 계정은 gallery/ 폴더에 새 파일만 올릴 수 있어요
drop policy if exists "bw uploaders add gallery photos" on storage.objects;
create policy "bw uploaders add gallery photos" on storage.objects
  for insert to authenticated
  with check (
    bucket_id = 'bw-photos'
    and (storage.foldername(name))[1] = 'gallery'
    and (select public.bw_can_upload())
  );
