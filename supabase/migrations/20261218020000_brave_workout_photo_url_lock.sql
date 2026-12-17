-- 사진 주소 잠금: 우리 Supabase 저장소의 gallery/ 폴더 주소만 받아요.
-- (예전 규칙은 주소 중간에 경로만 들어 있으면 다른 사이트 주소도 통과할 수 있었어요.)
-- 주소는 올린 파일 경로(path, thumb_path)와 정확히 같아야 해요.
drop policy if exists "anyone can add photos" on public.bw_photos;
create policy "anyone can add photos" on public.bw_photos
  for insert to anon, authenticated
  with check (
    path ~ '^gallery/[A-Za-z0-9_-]+\.jpg$'
    and url = 'https://wampcrfqwospncwjycod.supabase.co/storage/v1/object/public/bw-photos/' || path
    and (
      (thumb_url is null and thumb_path is null)
      or (thumb_path ~ '^gallery/[A-Za-z0-9_-]+\.jpg$'
          and thumb_url = 'https://wampcrfqwospncwjycod.supabase.co/storage/v1/object/public/bw-photos/' || thumb_path)
    )
    and char_length(coalesce(caption, '')) <= 200
    and char_length(coalesce(uploader, '')) <= 30
  );
