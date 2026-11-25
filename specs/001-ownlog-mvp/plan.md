# Implementation Plan: OwnLog(온로그) 블로그 MVP

**Branch**: `001-ownlog-mvp` | **Date**: 2026-10-07 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `/specs/001-ownlog-mvp/spec.md`

**Note**: This template is filled in by the `/speckit-plan` command; its definition describes the execution workflow.

## Summary

누구나 가입해 `/@아이디` 블로그를 갖고, 마크다운으로 글을 쓰고(임시저장 포함), 카테고리·태그·토픽으로
정리하며, 방문자는 공개 글을 둘러보고 검색하고, 회원은 댓글·좋아요·북마크·신고를 할 수 있는 멀티유저
블로그 MVP다(10개 User Story, FR-001~FR-050).

기술 접근: 이미 확정된 설계(`docs/ERD.md`, `docs/API명세서.md`)를 그대로 구현한다. Spring Boot REST API +
React(Vite) SPA를 분리하고, PostgreSQL 17을 Flyway로 관리하며, JWT(2시간)로 인증한다. 이번 clarify로
가입 동의 3개, 로그인 5회 실패 10분 잠금(`login_attempts`), 글 삭제·탈퇴 시 이미지 파일 삭제가 추가됐고
원본 문서에도 반영했다. 상세 선택 근거는 [research.md](research.md).

## Technical Context

**Language/Version**: Java 21 (백엔드), TypeScript 대신 JavaScript(ES2022) + JSX (프론트엔드) — research R-01, R-02

**Primary Dependencies**: Spring Boot 4.0.x (Web, Security, Data JPA, Validation), Flyway, JJWT, Apache Tika /
React 19, Vite, React Router, TanStack Query, react-markdown + rehype-sanitize

**Storage**: PostgreSQL 17 (`docker-compose.yml`, TZ Asia/Seoul), 업로드 이미지는 서버 로컬 디스크(Docker 볼륨)

**Testing**: spring-boot-starter-test(JUnit) + Testcontainers PostgreSQL / Vitest + React Testing Library — R-10

**Target Platform**: Linux 서버 1대(Oracle Cloud Always Free, Docker Compose: Nginx + Spring Boot + PostgreSQL),
PC·모바일 브라우저

**Project Type**: web-service (백엔드 REST API + 프론트엔드 SPA)

**Performance Goals**: 목록·검색·상세가 일반 네트워크에서 2초 안에 표시 (SC-003). 동시 사용자 수십 명 규모

**Constraints**: 2주 MVP(14일차까지 배포), 무료 인프라 1대, 이미지 5MB 이하, 페이지당 12개, 서버 1대라 별도 캐시 서버 없음

**Scale/Scope**: 화면 16개(요구사항 4장 + 약관·개인정보), API 37개, 테이블 12개, 사용자 수백 명 이하

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

| 원칙 | 확인 내용 | Phase 0 전 | Phase 1 후 |
|---|---|---|---|
| I. 문서가 기준 | 모든 FR에 `요구사항.md` 기능 ID가 있다. clarify 결정 3개를 `요구사항.md`·ERD·API 명세에 먼저 반영했다. data-model과 contracts는 원본을 가리키고 복사하지 않는다 | ✅ | ✅ |
| II. API 우선 | API 명세(37개, 공통 규칙, 에러 코드)가 구현 전에 확정돼 있다. 새 계약(동의 필드, `LOGIN_LOCKED`)도 명세에 먼저 적었다 | ✅ | ✅ |
| III. 마이크로 태스크 | tasks 단계에서 파일·기능 단위로 쪼갠다. 진행 단계(3 백엔드 → 4 프론트엔드)를 지킨다 | ✅ | ✅ |
| IV. 서버 보안 (NON-NEGOTIABLE) | BCrypt, 서버 권한 검사(403/404 규칙), 렌더링 sanitize(R-03), 파라미터 바인딩(JPA), 오류 메시지 통일, 탈퇴 토큰 거부, 업로드 MIME 검사(R-07), 로그인 잠금(R-05) | ✅ | ✅ |
| V. 확장 준비·MVP만 | 회원:블로그 1:N, 1인 1블로그는 서비스 로직. 2차 항목(Refresh Token, 관리자, 파일 정리 등)은 구현하지 않는다. 삭제는 서비스 계층에서 순서대로. 발행 필수 값·신고 규칙은 CHECK로도 보장 | ✅ | ✅ |
| VI. 동의 후 변경 | 설치·실행 명령은 quickstart에 제시만 하고 개발자가 실행한다. 원본 문서 수정은 개발자 승인 후 진행했다 | ✅ | ✅ |
| 기술 제약 | Java/Spring Boot, React/Vite, PostgreSQL 17, JWT 2시간 localStorage, 로컬 디스크 이미지, Oracle Cloud — 표와 일치 | ✅ | ✅ |

**결과: 위반 없음.** Complexity Tracking에 정당화할 항목이 없다.

참고(위반 아님): `login_attempts` 테이블이 새로 생겼다. spec FR-007을 만족하는 가장 단순한 영속 방식이고(R-05),
서버 재시작에도 잠금이 유지되며 Redis 같은 인프라를 추가하지 않는다.

## Project Structure

### Documentation (this feature)

```text
specs/001-ownlog-mvp/
├── plan.md              # 이 파일
├── research.md          # Phase 0: 버전·라이브러리 선택과 clarify 결정의 구현 방향
├── data-model.md        # Phase 1: 엔티티·검증 규칙·상태 변화 요약 (기준은 docs/ERD.md)
├── quickstart.md        # Phase 1: 로컬 실행과 검증 시나리오 Q-01~Q-17
├── contracts/
│   └── README.md        # Phase 1: 기준 계약(docs/API명세서.md) 안내와 대응표
├── checklists/
│   └── requirements.md  # spec 품질 체크리스트
└── tasks.md             # Phase 2 (/speckit-tasks에서 생성)
```

### Source Code (repository root)

```text
backend/                               # Spring Boot (Gradle)
├── build.gradle
└── src/
    ├── main/
    │   ├── java/com/ownlog/
    │   │   ├── global/                # 설정(Security, CORS, JPA Auditing), 에러 응답, 페이지 응답, JWT 필터
    │   │   ├── auth/                  # 가입·로그인·아이디 확인, login_attempts
    │   │   ├── user/                  # 내 정보, 프로필, 비밀번호, 탈퇴
    │   │   ├── blog/                  # 블로그 홈, 블로그 정보 수정
    │   │   ├── category/              # 카테고리 CRUD, 순서, 공개 범위
    │   │   ├── post/                  # 글, 임시저장, 목록·검색, 조회수
    │   │   ├── tag/                   # 태그, 태그 모아보기
    │   │   ├── topic/                 # 토픽 목록
    │   │   ├── comment/               # 댓글·답글
    │   │   ├── reaction/              # 좋아요, 북마크
    │   │   ├── report/                # 신고
    │   │   └── image/                 # 업로드, StorageService(로컬 디스크 구현)
    │   └── resources/
    │       ├── application.yml
    │       └── db/migration/          # Flyway SQL (V1__init.sql, 토픽 초기 데이터 등)
    └── test/java/com/ownlog/          # 도메인별 통합 테스트(Testcontainers)

frontend/                              # React + Vite
├── package.json
├── vite.config.js
└── src/
    ├── api/                           # fetch 래퍼, 도메인별 API 함수, 에러 코드 처리
    ├── components/                    # PostCard, Pagination, TopicChips, CategorySidebar, MarkdownView 등
    ├── pages/                         # 요구사항 4장 화면 + Terms, Privacy
    ├── hooks/                         # useAuth, useUnsavedChangesWarning 등
    └── routes.jsx                     # 라우트와 로그인 유도(돌아갈 주소 기억)

docker-compose.yml                     # (기존) 로컬 PostgreSQL. 배포용 compose는 5단계에서 따로 만든다
docs/                                  # (기존) ERD.md, API명세서.md — 기준 문서
```

**Structure Decision**: 백엔드와 프론트엔드를 분리하는 웹 애플리케이션 구조(`backend/`, `frontend/`)를 쓴다.
요구사항 5장의 "백엔드(REST API)와 프론트엔드(SPA) 분리"와 같다. 백엔드는 계층별이 아니라 **도메인별 패키지**로
나눠서, tasks를 User Story(도메인) 단위로 작게 쪼개기 쉽게 한다(원칙 III).

## 구현 순서 (요구사항 7장 일정과 맞춤)

| 일차 | 범위 | User Story |
|---|---|---|
| 4일차 | 백엔드 뼈대, Flyway 스키마, 공통 에러·페이지 응답, Security + JWT | 기반 |
| 5일차 | 가입(동의)·로그인(잠금)·블로그 자동 생성 | US1 |
| 6일차 | 글 발행·수정·삭제·상세, 이미지 업로드, 카테고리 | US2, US4 |
| 7일차 | 메인·블로그 홈 목록, 토픽, 임시저장 | US3, US5 |
| 8일차 | 검색·태그, 댓글, 좋아요·북마크, 신고, 내 정보·탈퇴 | US6~US10 |
| 9~12일차 | 프론트엔드 화면과 API 연동 (P1 → P2 → P3 순) | 전체 |
| 13~14일차 | 통합 테스트(quickstart Q-01~Q-17), 배포, README | 전체 |

## 결정 사항 (2026-10-07, 개발자가 추천안으로 진행 승인)

1. **약관·개인정보 처리 안내 문구**: 초안을 [`docs/legal/terms.md`](../../docs/legal/terms.md),
   [`docs/legal/privacy.md`](../../docs/legal/privacy.md)에 두고 `/terms`, `/privacy` 화면이 이 내용을 보여 준다.
   두 문서 맨 위에 "초안 — 배포 전 검토 필요"를 표시했고, `[ ]` 자리(운영자 이름, 연락처, 보관 기간 등)는
   배포 전에 채운다.
2. **버전**: Java 21, Spring Boot 4.0.x, React 19 + Vite, **JavaScript**(TypeScript 아님)로 확정한다(research R-01, R-02).

## 남은 확인 사항

- (해결, 2026-10-07) 글 삭제·탈퇴 후 이미지 파일이 남는 문제는 개발자가 "MVP에 정리 추가"로 결정했다.
  글을 지울 때 썸네일·본문 이미지 파일도 지운다(FR-026, research R-07, tasks T041). 개인정보 처리방침에도 반영했다.

## Complexity Tracking

위반 없음 — 해당 없음.
