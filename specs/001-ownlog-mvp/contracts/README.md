# Interface Contracts: OwnLog 블로그 MVP

**Date**: 2026-10-07

## 기준 계약

OwnLog가 밖으로 내놓는 인터페이스는 **REST API 하나**이고, 계약 원본은
[`docs/API명세서.md`](../../docs/API명세서.md)다(37개 API, 공통 규칙, 에러 코드).
같은 내용을 여기에 복사하면 두 곳이 어긋날 수 있어서, 이 폴더에는 **원본을 가리키는 안내와
spec과의 대응표만** 둔다(Constitution 원칙 I, II).

| 공통 규칙 | 값 |
|---|---|
| 주소 | `/api` 접두사, JSON |
| 인증 | `Authorization: Bearer {accessToken}` (2시간) |
| 성공 응답 | 데이터 그대로 |
| 실패 응답 | `{ code, message, fieldErrors[] }` (API 1.4, 3장) |
| 페이지 | `page`(1부터), `size`(기본 12) → `content`, `page`, `size`, `totalElements`, `totalPages` |
| 403 / 404 | 볼 수 없는 대상은 404, 볼 수는 있지만 권한이 없으면 403 |

## 이번 clarify로 바뀐 계약 (2026-10-07, 원본에 반영 완료)

| API | 변경 | spec |
|---|---|---|
| 4.1 `POST /api/auth/signup` | 요청에 `agreeTerms`, `agreePrivacy`, `confirmAge14`(모두 `true` 필수) 추가. 빠지거나 `false`면 `INVALID_INPUT` + `fieldErrors` | FR-005 |
| 4.2 `POST /api/auth/login` | 같은 이메일 5번 연속 실패 시 10분 동안 `429 LOGIN_LOCKED` (가입되지 않은 이메일도 같음) | FR-007 |
| 6.8 `DELETE /api/posts/{postId}`, 7.5 `DELETE /api/drafts/{postId}`, 4.7 탈퇴 | 썸네일·본문 이미지 파일도 삭제, 다른 글이 쓰는 파일은 유지(동작 설명만 추가, 응답은 같음) | FR-026 |
| 1.3, 3장 | 상태 코드 `429`, 에러 코드 `LOGIN_LOCKED` 추가 | FR-007 |

## User Story ↔ API 대응

| User Story | API (API명세서.md 절 번호) |
|---|---|
| US1 가입·로그인 | 4.1, 4.2, 4.3 |
| US2 글 쓰기·발행·수정 | 6.5, 6.6, 6.7, 6.8, 6.9, 11.1 |
| US3 둘러보기·읽기 | 5.1, 5.3, 6.1, 6.4, 6.5 |
| US4 카테고리 | 5.3 ~ 5.7 |
| US5 임시저장 | 7.1 ~ 7.6 |
| US6 검색·태그 | 6.2, 6.3 |
| US7 댓글 | 8.1 ~ 8.4 |
| US8 좋아요·북마크 | 9.1, 9.2, 4.8 |
| US9 신고 | 10.1, 10.2 |
| US10 내 정보·탈퇴 | 4.4 ~ 4.7, 5.2, 11.1 |

## 화면 계약 (프론트엔드 라우트)

화면 주소는 [`요구사항.md`](../../요구사항.md) 4장 화면 목록을 따른다. 이번에 `/terms`, `/privacy`(정적 화면)가 추가됐다.
