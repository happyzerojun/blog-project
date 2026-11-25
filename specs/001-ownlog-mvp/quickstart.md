# Quickstart: OwnLog 블로그 MVP 검증 가이드

**Date**: 2026-10-07 | **Spec**: [spec.md](spec.md) | **Contracts**: [contracts/README.md](contracts/README.md)

> 이 문서는 "다 만들었을 때 제대로 동작하는지" 확인하는 순서다. 구현 코드는 tasks 단계에서 다룬다.
> Constitution 원칙 VI에 따라 **아래 명령은 개발자가 직접 터미널에서 실행**한다.

## 1. 준비물

| 도구 | 버전 | 확인 |
|---|---|---|
| JDK | 21 | `java -version` |
| Node.js | 22 LTS 이상 | `node -v` |
| Docker Desktop | 최신 | `docker compose version` |

## 2. 로컬 실행 (백엔드·프론트엔드 뼈대가 생긴 뒤)

1. 프로젝트 루트에 `.env`를 만들고 `DB_PASSWORD`, `JWT_SECRET`(32바이트 이상)을 넣는다. `.env`는 저장소에 올리지 않는다.
2. DB 실행:
   ```bash
   docker compose up -d postgres
   ```
3. 백엔드 실행(Flyway가 스키마와 토픽 11개를 만든다):
   ```bash
   cd backend && ./gradlew bootRun
   ```
4. 프론트엔드 실행:
   ```bash
   cd frontend && npm install && npm run dev
   ```
5. 자동 테스트(Testcontainers가 PostgreSQL 17 컨테이너를 띄운다):
   ```bash
   cd backend && ./gradlew test
   ```

## 3. 검증 시나리오

각 시나리오는 spec의 User Story 수용 시나리오를 실제 화면이나 API로 확인하는 순서다.
기대 결과의 상세(상태 코드, 에러 코드)는 [`docs/API명세서.md`](../../docs/API명세서.md)를 따른다.

| # | 시나리오 | 기대 결과 | spec |
|---|---|---|---|
| Q-01 | 동의 체크 하나를 뺀 채 가입 | `400 INVALID_INPUT`, 해당 필드 `fieldErrors` | US1, FR-005 |
| Q-02 | 동의 3개 체크하고 `Nayoung@Gmail.com`으로 가입 → `/@아이디` 접속 | 블로그 "{닉네임}의 블로그"와 "미분류" 카테고리 보임 | US1, FR-004 |
| Q-03 | 같은 이메일을 소문자로 다시 가입 | `409 DUPLICATE_EMAIL` | US1 |
| Q-04 | 틀린 비밀번호로 5번 로그인 → 맞는 비밀번호로 로그인 | 5번째 이후 `429 LOGIN_LOCKED`, 맞는 비밀번호도 10분 동안 거부 | FR-007 |
| Q-05 | 가입하지 않은 이메일로 같은 시도 | Q-04와 응답이 똑같음 | FR-007, FR-049 |
| Q-06 | 글 작성(카테고리 미선택) → 발행 → 상세 | "미분류", 공개, 작성일 표시, 수정일 없음 | US2 |
| Q-07 | 본문에 `<script>alert(1)</script>` → 상세 열기 | 알림창이 뜨지 않음 | US2, FR-048 |
| Q-08 | 다른 계정으로 그 글 수정 API 호출 / 비공개로 바꾼 뒤 호출 | 공개일 때 `403`, 비공개일 때 `404` | US2, FR-021, FR-023 |
| Q-09 | 비회원으로 메인 → 토픽 칩 → 2페이지 → 새로고침 | 같은 토픽·같은 페이지 유지, 12개씩 | US3, FR-036 |
| Q-10 | 비공개 카테고리 만들고 글 3개 → 방문자로 사이드바·메인 확인 → 카테고리 삭제 | 방문자에게 안 보임, 삭제 후 글 3개는 "미분류" + 비공개 | US4, FR-015 |
| Q-11 | 제목 없이 임시저장 → 브라우저 닫기 → 임시저장 목록 | "제목 없음"으로 보이고 내용 그대로 | US5, SC-006 |
| Q-12 | `JPA`로 검색, `Java`/`java` 태그 글 모아보기 | 대소문자 구분 없이 모두 나옴 | US6 |
| Q-13 | 댓글 → 답글 → 댓글 삭제 → 답글 삭제 | "삭제된 댓글입니다" 표시 → 둘 다 사라짐 | US7 |
| Q-14 | 좋아요 "누르기" 요청 두 번 | 좋아요 수 1 | US8, SC-007 |
| Q-15 | 내 글 신고 / 남의 글 "기타" 사유 없이 신고 | `400 CANNOT_REPORT_OWN_CONTENT` / `400 INVALID_INPUT` | US9 |
| Q-16 | 탈퇴 → 기존 토큰으로 `/api/users/me` | `401 UNAUTHORIZED`, 남의 글에 단 댓글은 "탈퇴한 사용자" | US10, FR-008, FR-011 |
| Q-17 | 휴대폰 너비(360px)에서 메인·상세·작성·댓글 | 가로 스크롤 없이 동작 | SC-008 |

## 4. 배포 확인 (5단계)

- 배포 주소에서 Q-02, Q-06, Q-09, Q-11, Q-16을 다시 확인한다.
- 1MB가 넘는 이미지 업로드가 성공하는지 확인한다(Nginx `client_max_body_size`).
- 서버를 재시작한 뒤에도 업로드 이미지와 DB 데이터가 남아 있는지 확인한다(Docker 볼륨).
