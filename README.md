# 용기의 운동방 · BRAVE WORKOUT

운동 인증 모임 멤버 소개 페이지예요. 멤버 · 공지 · MBTI · 규칙 · 모임 기록 · 자기소개 탭이 있고, 관리자는 로그인해서 공지와 내용을 바로 고칠 수 있어요.

- 화면: 빌드 없는 정적 페이지 (`index.html`, `config.js`, `logo.webp`)
- 데이터: Supabase (표 이름은 모두 `bw_`로 시작)
- 배포: GitHub → Vercel

## 파일

| 파일 | 내용 |
| --- | --- |
| `index.html` | 페이지 전체 (디자인, 인트로 애니메이션, 관리자 기능) |
| `config.js` | Supabase 주소와 공개 키, 관리자 이메일 |
| `logo.webp` | 어두운 배경용 로고 |
| `supabase/migrations/…_brave_workout_init.sql` | 표, 권한(RLS), 사진 저장소 만들기 |
| `supabase/migrations/…_brave_workout_gallery.sql` | 사진 탭(모임 앨범)용 표 |
| `supabase/migrations/…_brave_workout_member_upload.sql` | 업로드 코드로 멤버도 사진 올리기 |

`config.js`가 비어 있으면 페이지 안에 든 기본 내용(규칙·운영진·모임 기록)만 보여요. 멤버 정보는 Supabase에서만 불러와요. 연결 전에는 관리자 기능도 꺼져 있어요.

## 처음 설정하기

### 1. Supabase

1. 새 프로젝트를 만들어요. 리전은 서울(Northeast Asia, Seoul)을 권해요.
2. **SQL Editor**에서 `supabase/migrations/…_brave_workout_init.sql` 내용을 붙여 넣고 실행해요.
   이어서 `…_brave_workout_gallery.sql`, `…_brave_workout_member_upload.sql` 순서로 실행해요. 사진 탭에 쓰는 표와 권한이에요. 이미 설정을 마친 프로젝트라면 이 두 파일만 실행하면 돼요.
3. 처음 데이터(멤버·모임·규칙·운영진)를 넣어요. 멤버 개인정보가 들어 있어서 이 공개 저장소에는 올리지 않고 따로 보관해요.
4. **Authentication → Users → Add user**에서 관리자 계정을 만들어요. 이메일과 비밀번호를 넣고 *Auto Confirm User*를 켜요.
5. SQL Editor에서 그 계정을 관리자로 등록해요.
   ```sql
   insert into public.bw_admins (user_id)
   select id from auth.users where email = '관리자이메일@example.com';
   ```
6. **Authentication → Sign In / Providers**에서 *Allow new users to sign up*을 꺼요. 꺼 두지 않아도 관리자 목록에 없는 사람은 아무것도 고칠 수 없어요. 하지만 꺼 두는 편이 깔끔해요.
7. **Project Settings → API Keys**에서 *Publishable key*(`sb_publishable_…`)를 복사하고, 프로젝트 URL도 함께 확인해요.

### 2. `config.js` 채우기

```js
window.BW_CONFIG = {
  supabaseUrl: 'https://프로젝트ref.supabase.co',
  supabaseKey: 'sb_publishable_…',
  adminEmail: '관리자이메일@example.com'
};
```

Publishable key와 URL은 브라우저에 공개되는 값이라 저장소에 올려도 괜찮아요. 쓰기 권한은 데이터베이스의 RLS가 막아요. **service_role / secret 키는 절대 넣지 마세요.**

### 3. Vercel

1. Vercel에서 **Add New → Project**를 누르고 이 GitHub 저장소를 가져와요.
2. Framework Preset은 **Other**로 두고, Build Command와 Output Directory는 비워 둬요.
3. **Deploy**를 누르면 끝이에요. 이후로는 GitHub에 올릴 때마다 자동으로 다시 배포돼요.

## 멤버 사진 올리기 (업로드 코드)

사진 탭의 **+ 사진 올리기**는 누구나 누를 수 있어요. 처음 한 번만 업로드 코드를 묻고, 그 휴대폰에서는 다시 묻지 않아요.
업로드 코드는 사진 올리기 전용 공용 계정의 비밀번호예요. 이 계정은 사진 추가만 할 수 있고, 지우기와 다른 내용 수정은 관리자만 할 수 있어요.

1. **Authentication → Users → Add user**에서 계정을 만들어요.
   - 이메일: `brave-photos@example.com` (`config.js`의 `memberEmail`과 같아야 해요)
   - 비밀번호: 업로드 코드로 쓸 값 (6자 이상)
   - *Auto Confirm User* 켜기
2. SQL Editor에서 업로드 계정으로 등록해요.
   ```sql
   insert into public.bw_uploaders (user_id)
   select id from auth.users where email = 'brave-photos@example.com';
   ```
3. 단톡방 공지에 업로드 코드를 올려요.

코드를 바꾸고 싶을 때는 SQL Editor에서 실행해요. 이미 코드를 넣은 휴대폰은 계속 올릴 수 있어요.
```sql
update auth.users set encrypted_password = extensions.crypt('새코드', extensions.gen_salt('bf'))
where email = 'brave-photos@example.com';
```

## 관리자 모드

1. 페이지 맨 아래 **관리자** 버튼을 누르고 비밀번호를 넣어요.
2. 로그인하면 이런 것들을 고칠 수 있어요.
   - 공지 쓰기 · 고정 · 수정 · 삭제
   - 멤버 추가 · 수정 · 사진 올리기 · 삭제, 탈퇴 처리와 복귀
   - 규칙 추가 · 수정 · 순서 바꾸기, 운영진 목록 수정
   - 모임 기록 추가 · 수정 · 삭제
   - 상단 소개 문구 수정
3. 수정 창의 **적용**을 누르는 즉시 저장되고, 모든 사람에게 바로 보여요.
4. 사진은 올릴 때 자동으로 긴 변 900px JPEG로 줄여서 `bw-photos` 저장소에 올라가요.

부방장도 관리하게 하려면 위 4~5단계처럼 계정을 하나 더 만들어 `bw_admins`에 넣어요. 그런 다음 `config.js`의 `adminEmail`을 비워 두면 로그인 창에 이메일 칸도 함께 보여요.

## 공개 범위

멤버 이름, 지역, 인스타 아이디, 자기소개는 링크를 아는 누구나 볼 수 있어요. 공개하고 싶지 않은 항목은 관리자 모드에서 비워 두면 화면에도 나오지 않아요.
