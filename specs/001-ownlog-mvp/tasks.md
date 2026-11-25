---

description: "OwnLog 블로그 MVP 구현 작업 목록"
---

# Tasks: OwnLog(온로그) 블로그 MVP

**Input**: Design documents from `/specs/001-ownlog-mvp/`

**Prerequisites**: plan.md, spec.md, research.md, data-model.md, contracts/README.md, quickstart.md

**Tests**: Constitution "개발 흐름과 품질 기준"에 따라 **권한, 공개 범위, 삭제 정합성** 규칙과 이번에 추가된
**가입 동의, 로그인 잠금**은 통합 테스트를 둔다(Testcontainers PostgreSQL, research R-10). 그 밖의 테스트는 선택이다.

**Organization**: User Story별로 묶었다. 각 Phase가 끝나면 그 Story만으로 동작을 확인할 수 있다.

## Format: `[ID] [P?] [Story] Description`

- **[P]**: 다른 파일이고 앞 작업에 의존하지 않아서 함께 진행할 수 있음
- **[Story]**: User Story 번호 (US1~US10)
- 기준 문서: 엔드포인트 절 번호는 `docs/API명세서.md`, 테이블 절 번호는 `docs/ERD.md`

## Path Conventions

- 백엔드: `backend/src/main/java/com/ownlog/{도메인}/`, 테스트 `backend/src/test/java/com/ownlog/{도메인}/`
- 마이그레이션: `backend/src/main/resources/db/migration/`
- 프론트엔드: `frontend/src/`

> Constitution 원칙 VI: 패키지 설치·서버 실행 명령은 **명령을 먼저 제시하고 개발자가 직접 실행**한다.
> 원칙 III: 한 작업 = 파일 하나 또는 기능 하나. 작업마다 확인하고 넘어간다.

---

## Phase 1: Setup (Shared Infrastructure)

**Purpose**: 백엔드·프론트엔드 프로젝트 뼈대

- [ ] T001 Spring Initializr 설정(Java 21, Spring Boot 4.0.x, Gradle Groovy, Web·Security·Data JPA·Validation·PostgreSQL·Flyway)을 제시하고 개발자가 `backend/`에 생성한다
- [ ] T002 `backend/build.gradle`에 JJWT, Apache Tika, Testcontainers(PostgreSQL) 의존성 추가
- [ ] T003 [P] `backend/src/main/resources/application.yml` 작성 (DB 접속은 `.env` 값, `ddl-auto: validate`, 시간대, multipart 5MB, JWT 만료 7200초)
- [ ] T004 [P] 루트 `.gitignore`에 `.env`, `backend/build/`, `frontend/node_modules/`, `uploads/` 추가하고 `.env.example`(DB_PASSWORD, JWT_SECRET 키만) 작성
- [ ] T005 [P] Vite React(JavaScript) 생성 명령을 제시하고 개발자가 `frontend/`에 생성한다. React Router, TanStack Query, react-markdown, rehype-sanitize 설치 명령도 함께 제시
- [ ] T006 [P] `frontend/vite.config.js`에 `/api`, `/uploads` 개발 프록시(백엔드 8080) 설정

---

## Phase 2: Foundational (Blocking Prerequisites)

**Purpose**: 모든 Story가 쓰는 스키마, 공통 응답, 인증

**⚠️ CRITICAL**: 이 Phase가 끝나야 User Story 작업을 시작할 수 있다

- [ ] T007 `backend/src/main/resources/db/migration/V1__init.sql`: ERD 3.1~3.10의 12개 테이블, CHECK 제약(발행 글 필수 값, 신고 대상 하나, "기타" 상세 사유), 부분 UNIQUE(기본 카테고리), `LOWER(name)` UNIQUE(태그), ERD 4장 인덱스
- [ ] T008 `backend/src/main/resources/db/migration/V2__seed_topics.sql`: 토픽 11개(요구사항 3.9 표의 slug·이름)
- [ ] T009 [P] `backend/src/main/java/com/ownlog/global/error/ErrorCode.java`, `ErrorResponse.java`, `GlobalExceptionHandler.java`: API 1.4 형식과 3장 에러 코드 전체(`LOGIN_LOCKED` 429 포함)
- [ ] T010 [P] `backend/src/main/java/com/ownlog/global/response/PageResponse.java`: `content`, `page`(1부터), `size`, `totalElements`, `totalPages` (API 1.5)
- [ ] T011 [P] `backend/src/main/java/com/ownlog/global/config/JpaAuditingConfig.java`와 `BaseTimeEntity.java`(`created_at`, `updated_at`, `Instant`)
- [ ] T012 `backend/src/main/java/com/ownlog/user/User.java`, `UserRepository.java` (ERD 3.1, 동의 시각 3개 포함)
- [ ] T013 `backend/src/main/java/com/ownlog/global/security/JwtProvider.java`: 발급·검증(HS256, `JWT_SECRET`, 2시간)
- [ ] T014 `backend/src/main/java/com/ownlog/global/security/JwtAuthenticationFilter.java`: 요청마다 `users.status = ACTIVE` 확인, 탈퇴 회원 토큰 거부 (FR-008)
- [ ] T015 `backend/src/main/java/com/ownlog/global/config/SecurityConfig.java`: stateless, BCrypt, 🔓/🔒 경로 규칙(API 0장), CORS, 401 응답을 `UNAUTHORIZED` 형식으로
- [ ] T016 [P] `backend/src/test/java/com/ownlog/support/IntegrationTestSupport.java`: Testcontainers PostgreSQL 17 + Flyway 공통 테스트 기반
- [ ] T017 [P] `frontend/src/api/client.js`: fetch 래퍼(토큰 헤더, 에러 `code` 처리, 401이면 토큰 삭제 후 로그인 유도)
- [ ] T018 [P] `frontend/src/routes.jsx`와 `frontend/src/hooks/useAuth.js`: 라우트 뼈대(요구사항 4장 + `/terms`, `/privacy`), 로그인 상태(localStorage), 보호 라우트가 돌아갈 주소를 기억 (FR-012)
- [ ] T019 [P] `frontend/src/components/Pagination.jsx`: 이전 / 번호 / 다음, `?page=` 쿼리와 동기화 (FR-036)

**Checkpoint**: 스키마가 Flyway로 만들어지고, 인증 필터와 공통 에러·페이지 응답이 동작한다

---

## Phase 3: User Story 1 - 가입하고 내 블로그 갖기 (Priority: P1) 🎯 MVP

**Goal**: 가입(동의 3개) → 블로그·"미분류" 자동 생성 → 로그인(5회 실패 10분 잠금) → 로그아웃

**Independent Test**: quickstart Q-01 ~ Q-05

### Tests for User Story 1

- [ ] T020 [P] [US1] `backend/src/test/java/com/ownlog/auth/SignupIntegrationTest.java`: 동의 누락·`false` → `INVALID_INPUT`, 이메일 대소문자 중복 → `DUPLICATE_EMAIL`, 예약어 아이디, 가입 시 블로그·"미분류" 생성
- [ ] T021 [P] [US1] `backend/src/test/java/com/ownlog/auth/LoginLockIntegrationTest.java`: 5회 실패 후 맞는 비밀번호도 `429 LOGIN_LOCKED`, 가입되지 않은 이메일도 같은 응답, 10분 뒤 해제, 성공 시 초기화

### Implementation for User Story 1

- [ ] T022 [P] [US1] `backend/src/main/java/com/ownlog/blog/Blog.java`, `BlogRepository.java` (ERD 3.2)
- [ ] T023 [P] [US1] `backend/src/main/java/com/ownlog/category/Category.java`, `CategoryRepository.java` (ERD 3.3)
- [ ] T024 [P] [US1] `backend/src/main/java/com/ownlog/auth/LoginAttempt.java`, `LoginAttemptRepository.java` (ERD 3.10)
- [ ] T025 [P] [US1] `backend/src/main/java/com/ownlog/auth/ReservedUsernames.java`: 예약어 목록
- [ ] T026 [US1] `backend/src/main/java/com/ownlog/auth/SignupService.java`: 검증(FR-001~FR-003, FR-005), 이메일 소문자, BCrypt, 동의 시각 저장, 블로그 + "미분류"를 한 트랜잭션으로 생성(FR-004)
- [ ] T027 [US1] `backend/src/main/java/com/ownlog/auth/LoginAttemptService.java`: 실패 기록·잠금 판정·성공 시 삭제 (FR-007, research R-05)
- [ ] T028 [US1] `backend/src/main/java/com/ownlog/auth/LoginService.java`: 잠금 확인 → 자격 확인(실패 응답 통일) → 토큰 발급 + `user.blogId` (FR-006)
- [ ] T029 [US1] `backend/src/main/java/com/ownlog/auth/AuthController.java`: API 4.1 가입, 4.2 로그인, 4.3 아이디 확인
- [ ] T030 [P] [US1] `frontend/src/pages/SignupPage.jsx`: 입력 5개 + 동의 체크 3개(약관·개인정보 링크), 아이디 실시간 확인, `fieldErrors` 표시
- [ ] T031 [P] [US1] `frontend/src/pages/LoginPage.jsx`: 로그인, `LOGIN_LOCKED` 안내, 원래 화면으로 돌아가기, 로그아웃(토큰 삭제)
- [ ] T032 [P] [US1] `frontend/src/pages/TermsPage.jsx`, `frontend/src/pages/PrivacyPage.jsx`: `docs/legal/terms.md`, `docs/legal/privacy.md` 내용 표시

**Checkpoint**: 가입·로그인·잠금이 동작하고 `/@아이디`에 빈 블로그가 생긴다

---

## Phase 4: User Story 2 - 글 쓰고 발행하고 고치기 (Priority: P1) 🎯 MVP

**Goal**: 마크다운 작성·발행·수정·삭제, 상세(렌더링·sanitize·조회수), 이미지 업로드

**Independent Test**: quickstart Q-06 ~ Q-08

### Tests for User Story 2

- [ ] T033 [P] [US2] `backend/src/test/java/com/ownlog/post/PostPermissionIntegrationTest.java`: 남의 공개 글 수정·삭제 403, 남의 비공개 글·비공개 카테고리 글 404, 작성자 본인 조회 시 조회수 불변 (FR-021, FR-023, FR-025)
- [ ] T034 [P] [US2] `backend/src/test/java/com/ownlog/post/PostDeleteIntegrationTest.java`: 글 삭제 시 댓글·좋아요·북마크·태그 연결·글/댓글 신고 함께 삭제, 썸네일·본문 이미지 파일 삭제, 다른 글이 쓰는 이미지 파일은 남음 (FR-026)
- [ ] T035 [P] [US2] `backend/src/test/java/com/ownlog/image/ImageUploadIntegrationTest.java`: 형식·5MB·확장자와 MIME 불일치 거부 (FR-020)

### Implementation for User Story 2

- [ ] T036 [P] [US2] `backend/src/main/java/com/ownlog/post/Post.java`, `PostRepository.java` (ERD 3.4, 상태·공개 범위·`edited_at`)
- [ ] T037 [P] [US2] `backend/src/main/java/com/ownlog/topic/Topic.java`, `TopicRepository.java`, `TopicController.java` (API 6.9)
- [ ] T038 [P] [US2] `backend/src/main/java/com/ownlog/tag/Tag.java`, `PostTag.java`, `TagService.java`: 허용 문자·개수·대소문자 무시·중복 합치기 (FR-018, FR-038)
- [ ] T039 [P] [US2] `backend/src/main/java/com/ownlog/image/StorageService.java`, `LocalStorageService.java`, `ImageController.java`: API 11.1, UUID 이름, Tika MIME 검사
- [ ] T040 [US2] `backend/src/main/java/com/ownlog/post/PostSummaryExtractor.java`: 요약(마크다운 제거)과 본문 첫 이미지 썸네일 추출 (FR-019)
- [ ] T041 [US2] `backend/src/main/java/com/ownlog/image/PostImageCleaner.java`: 썸네일·본문의 `/uploads/` 주소 추출, 다른 글 참조 확인, 커밋 뒤 `StorageService`로 파일 삭제(실패는 로그) (FR-026, research R-07)
- [ ] T042 [US2] `backend/src/main/java/com/ownlog/post/PostVisibilityPolicy.java`: 볼 수 있는 글 조건(ERD 4.1)과 403/404 판정 한곳에 모음
- [ ] T043 [US2] `backend/src/main/java/com/ownlog/post/PostService.java`: 바로 발행(6.6), 수정(6.7, 수정일 갱신 범위), 삭제(6.8, ERD 5장 순서, T041로 이미지 파일 삭제), 상세(6.5, 조회수 UPDATE 쿼리)
- [ ] T044 [US2] `backend/src/main/java/com/ownlog/post/PostController.java`: API 6.5 ~ 6.8
- [ ] T045 [P] [US2] `frontend/src/components/MarkdownView.jsx`: react-markdown + rehype-sanitize, 원시 HTML 비활성 (FR-048)
- [ ] T046 [P] [US2] `frontend/src/pages/WritePage.jsx`: 에디터 + 실시간 미리보기, 카테고리·태그·토픽·공개 여부·썸네일, 비공개 카테고리 안내, 이미지 업로드
- [ ] T047 [US2] `frontend/src/pages/PostDetailPage.jsx`: 본문, 작성자, 작성일·수정일, 태그(이름순), 토픽, 조회수, 좋아요 수, 수정·삭제 버튼(본인만)

**Checkpoint**: 글을 발행하고 상세에서 읽을 수 있다. US1 + US2 = 혼자 쓰는 블로그

---

## Phase 5: User Story 3 - 방문자가 글을 둘러보고 읽기 (Priority: P1) 🎯 MVP

**Goal**: 메인 최신·인기 탭, 토픽 칩, 카드 목록, 페이지 번호, 블로그 홈

**Independent Test**: quickstart Q-09

### Tests for User Story 3

- [ ] T048 [P] [US3] `backend/src/test/java/com/ownlog/post/PostListVisibilityIntegrationTest.java`: 메인·블로그 홈에서 비공개 글·비공개 카테고리 글·임시저장 글 제외, 주인에게도 메인은 같은 조건, 인기 탭 7일·좋아요 순·동률 최신순 (FR-033, SC-004)

### Implementation for User Story 3

- [ ] T049 [US3] `backend/src/main/java/com/ownlog/post/PostQueryRepository.java`: 메인(정렬·토픽), 블로그 글 목록(주인 여부), 페이지 쿼리
- [ ] T050 [US3] `backend/src/main/java/com/ownlog/post/PostListService.java`, `PostListController.java`: API 6.1, 6.4
- [ ] T051 [P] [US3] `backend/src/main/java/com/ownlog/blog/BlogController.java`, `BlogService.java`: API 5.1 블로그 홈 정보
- [ ] T052 [P] [US3] `frontend/src/components/PostCard.jsx`, `frontend/src/components/TopicChips.jsx`
- [ ] T053 [US3] `frontend/src/pages/MainPage.jsx`: 최신·인기 탭, 토픽 칩, `?tab=&topic=&page=` 유지
- [ ] T054 [US3] `frontend/src/pages/BlogHomePage.jsx`: 프로필·블로그 정보, 글 목록, 주인에게 "비공개" 표시

**Checkpoint**: 🎯 **MVP 완성 (US1 + US2 + US3)** — 가입해서 글을 쓰고, 방문자가 둘러보고 읽을 수 있다. 여기서 한 번 배포해 본다

---

## Phase 6: User Story 4 - 카테고리로 내 블로그 정리하기 (Priority: P2)

**Goal**: 카테고리 CRUD·순서·공개 범위, 사이드바 글 수

**Independent Test**: quickstart Q-10

### Tests for User Story 4

- [ ] T055 [P] [US4] `backend/src/test/java/com/ownlog/category/CategoryIntegrationTest.java`: 삭제 시 "미분류"로 이동, 비공개 카테고리 삭제 시 옮긴 글 비공개, "미분류" 삭제 거부, 30개 제한, 남의 카테고리 수정 거부, 사이드바 글 수(방문자/주인) (FR-014~FR-016)

### Implementation for User Story 4

- [ ] T056 [US4] `backend/src/main/java/com/ownlog/category/CategoryService.java`: 생성·수정·순서 변경·삭제(ERD 5장)·공개 범위
- [ ] T057 [US4] `backend/src/main/java/com/ownlog/category/CategoryController.java`: API 5.3 ~ 5.7
- [ ] T058 [P] [US4] `frontend/src/components/CategorySidebar.jsx`: 글 수, 🔒 표시(주인), 클릭 시 `?category=` 필터 (S-07)
- [ ] T059 [P] [US4] `frontend/src/pages/CategorySettingsPage.jsx`: 추가·이름 변경·순서 변경·공개 범위·삭제 확인

---

## Phase 7: User Story 5 - 쓰던 글 임시저장하고 이어 쓰기 (Priority: P2)

**Goal**: 수동 임시저장, 임시저장 목록, 이어 쓰기, 발행, 이탈 경고

**Independent Test**: quickstart Q-11

### Tests for User Story 5

- [ ] T060 [P] [US5] `backend/src/test/java/com/ownlog/post/DraftIntegrationTest.java`: 빈 제목 저장, 덮어쓰기, 발행 시 필수 검증, 남의 임시저장 글 404, 목록·검색에 안 나옴, 임시저장 글 삭제 시 이미지 파일 삭제 (FR-028~FR-031, FR-026)

### Implementation for User Story 5

- [ ] T061 [US5] `backend/src/main/java/com/ownlog/post/DraftService.java`: 처음 저장·덮어쓰기·목록(최근 저장순)·불러오기·삭제(T041로 이미지 파일 삭제)·발행 (ERD 5장 발행 규칙)
- [ ] T062 [US5] `backend/src/main/java/com/ownlog/post/DraftController.java`: API 7.1 ~ 7.6
- [ ] T063 [P] [US5] `frontend/src/hooks/useUnsavedChangesWarning.js`: 저장하지 않은 내용이 있을 때 이탈 경고 (FR-032)
- [ ] T064 [US5] `frontend/src/pages/WritePage.jsx`에 [임시저장] 버튼(새 글·이어쓰기 화면에만)과 "임시저장됨 (HH:mm)" 표시 추가
- [ ] T065 [P] [US5] `frontend/src/pages/DraftsPage.jsx`: "제목 없음" 표시, 이어 쓰기·삭제, 페이지 번호

---

## Phase 8: User Story 6 - 키워드와 태그로 글 찾기 (Priority: P2)

**Goal**: 키워드 검색, 태그 모아보기

**Independent Test**: quickstart Q-12

- [ ] T066 [US6] `backend/src/main/java/com/ownlog/post/PostQueryRepository.java`에 검색(`ILIKE`, 1~50자)과 태그별 목록 쿼리 추가 (FR-037, FR-038)
- [ ] T067 [US6] `backend/src/main/java/com/ownlog/post/PostListController.java`에 API 6.2 검색, 6.3 태그 모아보기 추가
- [ ] T068 [P] [US6] `backend/src/test/java/com/ownlog/post/SearchIntegrationTest.java`: 대소문자 무시, 볼 수 없는 글 제외, 빈 검색어·50자 초과 거부
- [ ] T069 [P] [US6] `frontend/src/pages/SearchPage.jsx`, `frontend/src/pages/TagPostsPage.jsx`

---

## Phase 9: User Story 7 - 댓글로 이야기 나누기 (Priority: P2)

**Goal**: 댓글·답글(1단계), 수정·삭제, 블로그 주인의 삭제, "삭제된 댓글입니다"

**Independent Test**: quickstart Q-13

### Tests for User Story 7

- [ ] T070 [P] [US7] `backend/src/test/java/com/ownlog/comment/CommentIntegrationTest.java`: 답글의 답글 거부, 주인이 남의 댓글 삭제 가능·남의 글 댓글은 불가, 삭제 표시와 마지막 답글 삭제 시 정리, 볼 수 없는 글에 댓글 불가 (FR-039~FR-041)

### Implementation for User Story 7

- [ ] T071 [US7] `backend/src/main/java/com/ownlog/comment/Comment.java`, `CommentRepository.java` (ERD 3.6)
- [ ] T072 [US7] `backend/src/main/java/com/ownlog/comment/CommentService.java`: 작성·수정("(수정됨)")·삭제 규칙(ERD 5장)
- [ ] T073 [US7] `backend/src/main/java/com/ownlog/comment/CommentController.java`: API 8.1 ~ 8.4
- [ ] T074 [US7] `frontend/src/components/CommentSection.jsx`: 일반 텍스트 출력(줄바꿈 유지), 답글 버튼은 댓글에만, 삭제 표시

---

## Phase 10: User Story 8 - 좋아요와 북마크 (Priority: P3)

**Goal**: 좋아요·북마크 누르기/취소(멱등), 북마크 목록

**Independent Test**: quickstart Q-14

- [ ] T075 [P] [US8] `backend/src/test/java/com/ownlog/reaction/ReactionIntegrationTest.java`: 같은 요청 두 번 → 1개, `like_count` 일치, 볼 수 없는 글 404, 비공개가 된 글은 북마크 목록에서 제외 (FR-042, FR-043, SC-007)
- [ ] T076 [P] [US8] `backend/src/main/java/com/ownlog/reaction/PostLike.java`, `Bookmark.java`와 Repository (ERD 3.7)
- [ ] T077 [US8] `backend/src/main/java/com/ownlog/reaction/ReactionService.java`: 좋아요 INSERT/DELETE와 `like_count ± 1`을 같은 트랜잭션으로, 북마크 추가·해제
- [ ] T078 [US8] `backend/src/main/java/com/ownlog/reaction/ReactionController.java`: API 9.1, 9.2와 `backend/src/main/java/com/ownlog/user/UserController.java`에 4.8 북마크 목록
- [ ] T079 [P] [US8] `frontend/src/components/LikeButton.jsx`, `frontend/src/components/BookmarkButton.jsx`, `frontend/src/pages/BookmarksPage.jsx`

---

## Phase 11: User Story 9 - 문제 있는 글과 댓글 신고하기 (Priority: P3)

**Goal**: 글·댓글 신고 접수(중복·자기 것·"기타" 규칙)

**Independent Test**: quickstart Q-15

- [ ] T080 [P] [US9] `backend/src/test/java/com/ownlog/report/ReportIntegrationTest.java`: 자기 글·댓글 거부, "기타" 상세 사유 필수, 중복 409, 삭제된 댓글·볼 수 없는 글의 댓글 거부 (FR-044, FR-045)
- [ ] T081 [US9] `backend/src/main/java/com/ownlog/report/Report.java`, `ReportRepository.java`, `ReportService.java`, `ReportController.java`: API 10.1, 10.2
- [ ] T082 [P] [US9] `frontend/src/components/ReportDialog.jsx`: 사유 선택, "기타" 상세 사유, 내 글·댓글에는 버튼 숨김

---

## Phase 12: User Story 10 - 내 정보 관리와 탈퇴 (Priority: P3)

**Goal**: 프로필·블로그 정보 수정, 비밀번호 변경, 탈퇴

**Independent Test**: quickstart Q-16

### Tests for User Story 10

- [ ] T083 [P] [US10] `backend/src/test/java/com/ownlog/user/WithdrawIntegrationTest.java`: 비밀번호 재확인, 글 삭제·댓글 유지("탈퇴한 사용자"), 개인정보 익명화, 프로필 사진 파일과 지워진 글의 이미지 파일 삭제, 기존 토큰 401, 같은 이메일 재가입 가능·아이디 재사용 불가 (FR-011, FR-008)

### Implementation for User Story 10

- [ ] T084 [US10] `backend/src/main/java/com/ownlog/user/UserService.java`: 내 정보(4.4), 프로필 수정(4.5, 이전 프로필 사진 삭제), 비밀번호 변경(4.6)
- [ ] T085 [US10] `backend/src/main/java/com/ownlog/user/WithdrawService.java`: ERD 5장 탈퇴 순서(글 삭제 규칙과 T041 이미지 삭제 재사용, 좋아요 수 보정, Soft Delete와 익명화)
- [ ] T086 [US10] `backend/src/main/java/com/ownlog/user/UserController.java`에 API 4.4 ~ 4.7, `backend/src/main/java/com/ownlog/blog/BlogController.java`에 5.2 블로그 정보 수정 추가
- [ ] T087 [P] [US10] `frontend/src/pages/SettingsPage.jsx`: 프로필·블로그 정보, 비밀번호 변경, 탈퇴(비밀번호 확인, 되돌릴 수 없다는 안내)

---

## Phase 13: Polish & Cross-Cutting Concerns (13~14일차)

**Purpose**: 반응형, 보안 점검, 배포, 문서

- [ ] T088 [P] `frontend/src/` 전체 화면을 360px 너비에서 점검하고 반응형 스타일 보완 (FR-050, SC-008)
- [ ] T089 [P] 보안 점검: 오류 응답에 내부 정보가 없는지, 모든 🔒/👤 API가 서버에서 권한을 검사하는지 API 0장 표 기준으로 확인 (FR-046~FR-049)
- [ ] T090 `deploy/docker-compose.prod.yml`, `deploy/nginx.conf`: Nginx(정적 파일, `/uploads`, `/api` 프록시, `client_max_body_size 6m`) + Spring Boot + PostgreSQL 17, 업로드·DB 볼륨 (research R-11)
- [ ] T091 Oracle Cloud 배포 절차를 제시하고 개발자가 실행한다. 막히면 무료 PaaS 조합으로 전환
- [ ] T092 `docs/legal/terms.md`, `docs/legal/privacy.md`의 `[ ]` 자리(운영자, 연락처, 보관 기간, 위탁·국외 이전)를 채우고 초안 표시 제거 여부 결정
- [ ] T093 quickstart.md Q-01 ~ Q-17을 로컬과 배포 환경에서 실행하고 결과 기록
- [ ] T094 [P] `README.md`: 실행 방법, 환경 변수, 배포 주소, 문서 링크

---

## Dependencies & Execution Order

### Phase Dependencies

- **Setup (Phase 1)** → **Foundational (Phase 2)** → User Story Phase들 → **Polish (Phase 13)**
- Phase 2가 끝나기 전에는 어떤 Story도 시작하지 않는다

### User Story Dependencies

| Story | 먼저 필요한 것 | 비고 |
|---|---|---|
| US1 (P1) | Phase 2 | 회원·블로그·카테고리 엔티티를 만든다 |
| US2 (P1) | US1 | 글은 블로그·카테고리에 속한다 |
| US3 (P1) | US2 | 목록에 보일 글이 필요하다 |
| US4 (P2) | US2 | 카테고리 삭제 시 글 이동 |
| US5 (P2) | US2 | 같은 `posts` 테이블, `WritePage.jsx` 확장 |
| US6 (P2) | US3 | `PostQueryRepository`, `PostListController` 확장 |
| US7 (P2) | US2 | |
| US8 (P3) | US2 (북마크 목록은 US3의 카드 재사용) | |
| US9 (P3) | US2, US7 (댓글 신고) | |
| US10 (P3) | US2, US7 (탈퇴 시 글 삭제·댓글 유지) | |

### Within Each User Story

- 테스트 작업을 먼저 쓰고 실패하는 것을 확인한 뒤 구현한다
- 엔티티 → 서비스 → 컨트롤러 → 프론트엔드 화면 순서
- 1인 개발이므로 `[P]`는 "순서를 바꿔도 되는 작업"이라는 뜻으로 읽는다

### Parallel Opportunities

- Phase 1의 T003~T006, Phase 2의 T009~T011·T016~T019
- US4, US5, US7은 US2가 끝나면 서로 독립이다
- 백엔드 API가 끝난 Story의 프론트엔드 화면은 다음 Story 백엔드와 번갈아 진행할 수 있다

---

## Parallel Example: User Story 1

```bash
# 테스트 먼저 (서로 다른 파일)
Task: "SignupIntegrationTest.java — 동의·중복·예약어·블로그 자동 생성"
Task: "LoginLockIntegrationTest.java — 5회 실패 10분 잠금"

# 엔티티 (서로 다른 파일)
Task: "Blog.java, BlogRepository.java"
Task: "Category.java, CategoryRepository.java"
Task: "LoginAttempt.java, LoginAttemptRepository.java"
```

---

## Implementation Strategy

### MVP First (US1 + US2 + US3)

1. Phase 1 Setup → Phase 2 Foundational (4일차)
2. US1 가입·로그인 (5일차) → **검증**: Q-01 ~ Q-05
3. US2 글 쓰기 (6일차) → **검증**: Q-06 ~ Q-08
4. US3 둘러보기 (7일차) → **검증**: Q-09 → 🎯 **MVP 데모 가능**
5. 일정이 밀리면 여기서 배포(T090, T091)를 먼저 해 두고 나머지를 붙인다

### Incremental Delivery

1. P2: US4 카테고리 → US5 임시저장 → US6 검색·태그 → US7 댓글
2. P3: US8 좋아요·북마크 → US9 신고 → US10 내 정보·탈퇴
3. 각 Story를 붙일 때마다 그 Story의 quickstart 시나리오와 앞 Story의 테스트를 다시 돌린다

### 요구사항 7장 일정과의 관계

plan.md의 일정은 백엔드(4~8일차)를 먼저 끝내고 프론트엔드(9~12일차)를 몰아서 하는 순서다. 이 tasks는
Story마다 프론트엔드 작업을 함께 적었지만, **일정대로 백엔드 작업을 먼저 모두 하고 프론트엔드 작업을 나중에
해도 된다.** 그때도 Story 순서(P1 → P2 → P3)는 지킨다.

---

## Notes

- 총 94개 작업 (Setup 6, Foundational 13, US1 13, US2 15, US3 7, US4 5, US5 6, US6 4, US7 5, US8 5, US9 3, US10 5, Polish 7)
- 각 작업은 파일 하나 또는 기능 하나다(원칙 III). 작업 하나를 끝낼 때마다 변경점을 설명하고 확인받는다(원칙 VI)
- API 명세나 ERD와 다르게 만들어야 하면 코드보다 문서를 먼저 고친다(원칙 I)
- 2차 범위(요구사항 6장)는 작업에 넣지 않았다
