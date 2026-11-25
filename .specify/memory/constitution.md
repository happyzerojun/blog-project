<!--
Sync Impact Report
- Version change: (template) → 1.0.0
- Modified principles: 템플릿 자리표시자 5개 → 원칙 6개로 새로 정의
  - I. 문서가 기준이다 (Docs as Source of Truth)
  - II. API 우선 (API First)
  - III. 작게 나눠서 진행 (Micro Tasks)
  - IV. 서버에서 지키는 보안 (Server-side Security) — NON-NEGOTIABLE
  - V. 확장은 준비하고 구현은 MVP만 (Extensible Data, Minimal Scope)
  - VI. 동의를 받고 바꾼다 (Consent before Change)
- Added sections: 기술 제약, 개발 흐름과 품질 기준, Governance
- Removed sections: 없음
- Templates: plan/spec/tasks 템플릿은 실행 시점에 이 문서를 읽으므로 수정하지 않음 (✅ 변경 불필요)
- Follow-up TODOs: 없음
- 근거 문서: claude_md.md, 요구사항.md, 요구사항-공통.md, docs/ERD.md, docs/API명세서.md, docker-compose.yml
-->

# OwnLog(온로그) Constitution

## Core Principles

### I. 문서가 기준이다 (Docs as Source of Truth)

- 기능의 기준은 `요구사항.md`(기능 ID: U-, B-, P-, D-, S-, C-, K-, R-, T-)이고, 데이터 구조는
  `docs/ERD.md`, 외부 계약은 `docs/API명세서.md`가 기준이다.
- 요구사항, ERD, API 명세와 다르게 구현해야 하면 코드보다 **문서를 먼저** 고치고 변경 이력을 남긴다.
- 모든 spec, plan, task는 근거가 되는 기능 ID를 적는다. 근거 ID가 없는 기능은 만들지 않는다.
- 팀 공통 문서(`요구사항-공통.md`)의 CF-/NF- 항목과의 대응은 `요구사항.md` 9장 대응표로 관리한다.

근거: 1인 개발에서 결정이 대화에만 남으면 금방 사라진다. 이미 확정한 2단계 결정 사항(요구사항 8장)을
되묻거나 뒤집지 않으려면 문서가 기준이어야 한다.

### II. API 우선 (API First)

- 백엔드 코드를 쓰기 전에 REST API 명세와 JSON 응답 구조를 먼저 확정한다.
- 모든 API는 `/api` 접두사를 쓰고, 성공은 데이터 그대로, 실패는 통일된 에러 형식(에러 코드 포함)으로
  응답한다. 페이지 번호는 1부터 시작하고, 목록 응답에는 전체 개수와 전체 페이지 수를 담는다.
- 같은 요청이 여러 번 와도 결과가 같아야 하는 동작(좋아요, 북마크)은 누르기와 취소를 별도 요청으로 둔다.
- API 명세에 없는 엔드포인트를 추가하거나 응답 모양을 바꾸면 `docs/API명세서.md`를 먼저 고친다.

근거: 백엔드(REST API)와 프론트엔드(SPA)를 분리해서 개발하므로, 계약이 먼저 고정돼야 양쪽을 따로
진행할 수 있다.

### III. 작게 나눠서 진행 (Micro Tasks)

- 한 번에 전체 코드를 작성하지 않는다. 작업 단위는 파일 하나 또는 기능 하나(컴포넌트, 서비스 로직)다.
- 작업은 프로젝트 진행 단계(1 기획 → 2 설계 → 3 백엔드 → 4 프론트엔드 → 5 테스트·배포·문서) 중
  지금 단계에만 집중한다.
- 에러가 나면 원인을 먼저 분석하고, 근거와 함께 수정안을 낸다.

근거: 2주 MVP 일정에서 큰 변경은 검토와 되돌리기가 어렵다. 작은 단위여야 매번 확인하고 넘어갈 수 있다.

### IV. 서버에서 지키는 보안 (Server-side Security) — NON-NEGOTIABLE

- 비밀번호는 원문으로 저장하지 않고 단방향 해시(BCrypt)로 저장한다.
- 작성자 권한(글·댓글 수정과 삭제, 임시저장 글 접근, 카테고리 관리)은 **서버에서** 검사한다.
  화면에서만 막는 것은 보안으로 인정하지 않는다.
- 마크다운 본문과 댓글에 들어온 스크립트는 화면에 보일 때 실행되지 않아야 한다(XSS 방지, sanitize 필수).
  DB 쿼리는 파라미터 바인딩으로만 만든다(SQL Injection 방지).
- 오류 메시지는 계정 존재 여부나 시스템 내부를 드러내지 않는다. 로그인 실패는 이메일과 비밀번호 중
  무엇이 틀렸는지 구분하지 않는다.
- 비공개 글과 비공개 카테고리의 글은 남에게 "존재하지 않는 글"로 응답한다. 탈퇴한 회원의 토큰은
  만료 전이라도 거부한다.
- 업로드 파일은 확장자와 실제 내용(MIME)을 모두 검사하고, 저장 이름은 서버가 만든다.

근거: 실제로 배포하는 서비스이고 인증 토큰을 브라우저 저장소에 두기로 했으므로, 위 규칙 중 하나라도
빠지면 바로 계정 탈취나 비공개 글 노출로 이어진다.

### V. 확장은 준비하고 구현은 MVP만 (Extensible Data, Minimal Scope)

- 회원과 블로그는 1:N으로 설계하고, 블로그에 속한 데이터(글, 카테고리)는 블로그를 참조한다.
  "1인 1블로그" 같은 MVP 제한은 DB가 아니라 애플리케이션 계층에서 건다.
- `요구사항.md` 6장의 2차 개발 범위(관리자, 소셜 로그인, Refresh Token, 구독, 알림, 자동 저장 등)는
  MVP에서 구현하지 않는다. 필요한 경우 데이터 구조만 막히지 않게 둔다.
- 삭제 순서와 집계 값(좋아요 수 등) 보정은 DB의 CASCADE에 맡기지 않고 서비스 계층에서 명시적으로
  처리한다.
- 정합성이 중요한 규칙(발행 글의 필수 값, 신고 "기타"의 상세 사유 등)은 서비스 로직과 DB 제약 양쪽에서
  보장한다.

근거: 2주 안에 배포하려면 범위를 지켜야 하고, 2차 기능을 열 때 데이터 이전 없이 확장하려면 구조는 미리
준비해야 한다.

### VI. 동의를 받고 바꾼다 (Consent before Change)

- 로컬 파일을 만들거나 고치거나 지우기 전에 바꿀 파일 목록과 이유를 설명하고 개발자의 동의를 받는다.
- 기존 코드를 고칠 때는 변경점(diff)을 설명하고, 기존 비즈니스 로직이 의도치 않게 사라지지 않게 한다.
- 패키지 설치(npm, gradle 등)나 서버 실행 명령은 먼저 제시하고, 개발자가 직접 터미널에서 실행한다.

근거: 개발자가 모든 변경을 이해하고 직접 관리하는 1인 프로젝트이기 때문이다(`claude_md.md` 3장).

## 기술 제약

| 항목 | 결정 |
|---|---|
| 백엔드 | Java, Spring Boot, REST API, Spring Data JPA |
| 프론트엔드 | React, Vite (SPA), 반응형 웹(PC와 모바일 브라우저) |
| 데이터베이스 | PostgreSQL 17 (로컬은 `docker-compose.yml`, 시간대 `Asia/Seoul`). 스키마는 마이그레이션으로 관리 |
| 인증 | JWT Access Token(만료 2시간, 브라우저 localStorage 저장). Refresh Token은 2차 |
| 이미지 저장 | 서버 로컬 디스크(Docker 볼륨). 저장소는 인터페이스로 분리해 나중에 외부 저장소로 바꿀 수 있게 한다 |
| 배포 | Oracle Cloud Always Free 서버 1대에 Docker Compose(Nginx, Spring Boot, PostgreSQL). 막히면 무료 PaaS 조합 |
| 비밀값 | DB 비밀번호 등 비밀값은 `.env`로 주입하고 저장소에 올리지 않는다 |

기술을 바꾸려면 이 표와 `요구사항.md`를 함께 고치고 이유를 남긴다.

## 개발 흐름과 품질 기준

- Spec Kit 흐름은 진행 단계에 맞춘다: `/speckit-specify`·`/speckit-clarify`(1단계 확인) →
  `/speckit-plan`(2단계 설계와 대조) → `/speckit-tasks` → `/speckit-implement`(3·4단계).
- plan 단계에서는 이 Constitution의 원칙 I~VI을 모두 확인하고, 어긋나는 부분이 있으면 이유를 적는다.
- 각 user story의 수용 시나리오(Given/When/Then)는 검증 가능한 테스트로 옮길 수 있게 쓴다.
  권한, 공개 범위, 삭제 정합성 규칙은 반드시 테스트로 확인한다.
- 5단계에서 통합 테스트와 배포 확인을 마치고 README를 작성해야 MVP를 완료로 본다.

## Governance

- 이 Constitution은 개별 spec, plan, task보다 우선한다. 충돌하면 이 문서를 따른다.
- 개정하려면 바꿀 내용과 이유를 적고 개발자(프로젝트 소유자)가 승인한다. 승인 뒤 버전과
  Last Amended 날짜를 갱신한다.
- 버전 규칙: 원칙을 없애거나 뜻을 바꾸면 MAJOR, 원칙·섹션을 추가하거나 크게 넓히면 MINOR,
  문구 정리는 PATCH를 올린다.
- 작업 지침은 `claude_md.md`를 따른다. 이 문서와 다르면 이 문서를 고쳐서 맞춘다.

**Version**: 1.0.0 | **Ratified**: 2026-10-07 | **Last Amended**: 2026-10-07
