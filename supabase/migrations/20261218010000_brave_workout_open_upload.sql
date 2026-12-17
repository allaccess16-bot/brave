-- 누구나 사진 올리기 (로그인·코드 없이)
-- 먼저 …_brave_workout_gallery.sql 을 실행한 뒤에 실행해요.
-- 로그인하지 않은 사람도 할 수 있는 건 "사진 추가" 하나뿐이에요.
-- 사진 지우기와 다른 내용 수정은 지금처럼 관리자만 해요.

-- 예전 업로드 코드 방식이 남아 있으면 정리
drop policy if exists "uploaders insert" on public.bw_photos;
drop policy if exists "bw uploaders add gallery photos" on storage.objects;
drop function if exists public.bw_can_upload();
drop table if exists public.bw_uploaders;

-- 누가 올렸는지 (닉네임, 선택)
alter table public.bw_photos add column if not exists uploader text;

-- 사진 기록 추가: 누구나. 단, 이 사이트 저장소의 gallery/ 사진만, 글자 수 제한
drop policy if exists "admins insert" on public.bw_photos;
drop policy if exists "anyone can add photos" on public.bw_photos;
create policy "anyone can add photos" on public.bw_photos
  for insert to anon, authenticated
  with check (
    path like 'gallery/%'
    and url like '%/storage/v1/object/public/bw-photos/gallery/%'
    and (thumb_url is null or thumb_url like '%/storage/v1/object/public/bw-photos/gallery/%')
    and char_length(coalesce(caption, '')) <= 200
    and char_length(coalesce(uploader, '')) <= 30
  );
grant insert on public.bw_photos to anon, authenticated;

-- 사진 파일: 누구나 gallery/ 폴더에 새 JPEG 파일만 올릴 수 있어요 (덮어쓰기·지우기는 안 돼요)
-- 파일 크기(5MB)와 형식 제한은 bw-photos 버킷 설정이 막아요.
drop policy if exists "bw anyone add gallery photos" on storage.objects;
create policy "bw anyone add gallery photos" on storage.objects
  for insert to anon, authenticated
  with check (
    bucket_id = 'bw-photos'
    and (storage.foldername(name))[1] = 'gallery'
    and lower(storage.extension(name)) = 'jpg'
  );
