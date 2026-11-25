# Phase 0 Research: OwnLog 블로그 MVP

**Date**: 2026-10-07 | **Spec**: [spec.md](spec.md) | **Plan**: [plan.md](plan.md)

이미 확정된 결정(`요구사항.md` 8장, `docs/ERD.md`, `docs/API명세서.md`)은 다시 조사하지 않았다.
여기에는 문서에 없던 **버전·라이브러리 선택**과 이번 clarify에서 새로 생긴 결정의 구현 방향만 적는다.

---

## R-01. 백엔드 언어와 프레임워크 버전

- **Decision** (2026-10-07 확정): Java 21 (LTS), Spring Boot 4.0.x, Gradle(Kotlin DSL 아님, Groovy DSL)
- **Rationale**: 요구사항은 "Java, Spring Boot"까지만 정했다. 2026-10 기준 Spring Boot 3.5의 무료 지원이
  끝났으므로 새 프로젝트는 4.0.x로 시작한다. Java 21은 Boot 4가 지원하는 LTS 중 자료가 가장 많다.
- **Alternatives considered**: Java 25 LTS(더 새롭지만 라이브러리·자료 호환 확인 부담), Spring Boot 3.5
  (자료는 많지만 지원 종료), Maven(팀 선호가 없으면 Gradle이 Spring Initializr 기본값).

## R-02. 프론트엔드 도구

- **Decision** (2026-10-07 확정): React 19 + Vite(최신 안정판) + React Router, 언어는 JavaScript, 서버 상태는 TanStack Query, HTTP는 fetch 래퍼 하나
- **Rationale**: 페이지 번호를 URL 쿼리(`?page=`, `?topic=`)에 두기로 해서 라우터의 search params가 필요하다.
  목록·상세·좋아요 수 같은 서버 데이터는 캐시와 재요청 관리가 있는 라이브러리가 코드가 가장 적다.
- **Alternatives considered**: Redux(이 규모에는 과함), axios(fetch로 충분), Next.js(SPA 분리 원칙과 다름, SEO는 2차).

## R-03. 마크다운 에디터와 XSS 방지

- **Decision**: 작성은 `textarea` + 실시간 미리보기, 렌더링은 `react-markdown` + `rehype-sanitize`(기본 스키마).
  원시 HTML 렌더링 플러그인(`rehype-raw`)은 쓰지 않는다. 댓글은 마크다운을 쓰지 않고 텍스트로만 출력한다.
- **Rationale**: Constitution IV와 요구사항 8장("localStorage 저장은 sanitize 필수 조건")을 만족하는 가장
  단순한 조합이다. 본문은 원문 그대로 저장하고 보여 줄 때 sanitize한다(ERD 3.4).
- **Alternatives considered**: 서버 저장 시 sanitize(원문 손실), 무거운 WYSIWYG 에디터(2주 일정에 부담).

## R-04. 인증 구현

- **Decision**: Spring Security 무상태(stateless) 필터 + JWT(HS256, 비밀키는 `.env`), 만료 2시간.
  필터에서 요청마다 `users.status = ACTIVE`를 확인한다. 비밀번호는 `BCryptPasswordEncoder`.
- **Rationale**: 요구사항 U-03, 8장, ERD 3.1 그대로다.
- **Alternatives considered**: 세션 방식(요구사항에서 JWT로 확정), Refresh Token(2차).

## R-05. 로그인 실패 제한 (Clarification Q2 → FR-007)

- **Decision**: `login_attempts` 테이블(이메일 소문자 값이 PK)에 연속 실패 횟수와 `locked_until`을 저장한다.
  5번째 실패에 10분 잠금, 성공하면 행 삭제. 잠긴 동안은 비밀번호가 맞아도 `429 LOGIN_LOCKED`.
  가입되지 않은 이메일도 똑같이 기록한다. (ERD 3.10, API 4.2)
- **Rationale**: 서버를 재시작해도 잠금이 유지되고, 서버 1대 구성에서 별도 저장소(Redis)가 필요 없다.
  계정이 없는 이메일에도 같은 규칙을 적용해야 응답 차이로 가입 여부를 알 수 없다(NF-06).
- **Alternatives considered**: 메모리 캐시(재시작하면 풀림), Redis(인프라 추가), IP 기준 제한(공유 IP 오탐).
- **Accepted risk**: 남의 이메일로 일부러 5번 틀려 그 사람을 10분 동안 못 들어오게 할 수 있다. 10분으로 짧고
  MVP 규모에서는 감수한다. 2차에서 IP 기준 제한이나 CAPTCHA를 함께 검토한다.

## R-06. 가입 동의 (Clarification Q1 → FR-005)

- **Decision**: 가입 요청에 `agreeTerms`, `agreePrivacy`, `confirmAge14`(모두 `true` 필수)를 받고
  `users`에 동의 시각 3개를 저장한다. 약관과 개인정보 처리 안내는 프론트엔드의 정적 화면(`/terms`, `/privacy`).
- **Rationale**: 공개 배포하는 서비스라 개인정보 수집 동의가 필요하고, 만 14세 미만은 보호자 동의가 필요해서
  MVP에서는 만 14세 이상만 받는다.
- **Alternatives considered**: 동의 이력 테이블과 약관 버전 관리(2차), 선택 동의 항목(필요한 기능 없음).
- **문구**: 초안을 `docs/legal/terms.md`, `docs/legal/privacy.md`에 두었다(2026-10-07). 배포 전 검토 필요.

## R-07. 이미지 저장과 정리 (Clarification Q3 → FR-026)

- **Decision**: `StorageService` 인터페이스 + 로컬 디스크 구현(`/uploads/yyyy/MM/{uuid}.{ext}`, Docker 볼륨).
  MIME 검사는 Apache Tika로 파일 앞부분을 읽어 확인한다. 프로필 사진은 바꾸거나 탈퇴할 때 바로 지운다.
- **Decision (이미지 삭제, 2026-10-07 변경)**: 글(임시저장 글 포함)을 지울 때 `PostImageCleaner`가
  `thumbnail_url`과 본문 마크다운의 `/uploads/...` 주소를 모으고, 다른 글의 썸네일·본문에 같은 주소가 없는
  파일만 지운다. 파일 삭제는 트랜잭션 커밋 뒤(`@TransactionalEventListener(AFTER_COMMIT)`)에 하고 실패는 로그만 남긴다.
  탈퇴도 같은 글 삭제 경로를 쓴다.
- **Rationale**: 개인정보 처리방침에 "탈퇴하면 지운다"고 쓰려면 글 이미지도 지워야 한다. 파일 추적 테이블 없이도
  본문 주소로 충분히 찾을 수 있다. 커밋 뒤에 지워야 DB 롤백 때 파일만 사라지는 일이 없다.
- **Alternatives considered**: `uploaded_files` 추적 테이블(정확하지만 2주 일정에 부담, 2차), 확장자만 검사(위조 파일 통과),
  S3/Cloudinary(2차로 교체 가능하게만 둠), 다른 글 참조 확인 생략(복사해 쓴 이미지가 다른 글에서 깨짐).
- **남는 범위(2차)**: 글을 고치면서 본문에서 뺀 이미지, 업로드만 하고 쓰지 않은 이미지.

## R-08. DB 마이그레이션

- **Decision**: Flyway(SQL 파일). 토픽 11개 초기 데이터, CHECK 제약, 부분 UNIQUE 인덱스,
  대소문자 무시 태그 인덱스(`lower(name)`)도 Flyway에서 만든다. JPA `ddl-auto`는 `validate`.
- **Rationale**: ERD에 "JPA로는 만들 수 없어서 Flyway SQL로 만든다"고 이미 적혀 있다(ERD 3.4, 3.9).
- **Alternatives considered**: Liquibase(YAML 장점이 이 규모에는 작음), `ddl-auto=update`(제약 누락 위험).

## R-09. 키워드 검색

- **Decision**: MVP는 `ILIKE '%키워드%'`(제목·본문), 볼 수 있는 글 조건과 함께. 발행 최신순.
- **Rationale**: ERD 4장에 이미 정해져 있다. 데이터가 적은 MVP에서는 충분하다.
- **Alternatives considered**: `pg_trgm`, Full-Text Search(2차).

## R-10. 테스트 전략

- **Decision**:
  - 백엔드: `spring-boot-starter-test`(JUnit) + **Testcontainers PostgreSQL 17**로 통합 테스트.
    권한(403/404), 공개 범위, 삭제 정합성, 로그인 잠금, 동의 검증은 반드시 API 수준 테스트로 확인한다.
  - 프론트엔드: Vitest + React Testing Library로 페이지네이션, 임시저장 상태 표시, 로그인 유도 같은 동작만.
  - 5단계에서 quickstart.md의 시나리오를 실제 배포 환경에서 손으로 확인한다.
- **Rationale**: Constitution "개발 흐름과 품질 기준"(권한·공개 범위·삭제 규칙은 반드시 테스트).
  CHECK 제약과 부분 인덱스는 H2에서 똑같이 동작하지 않으므로 실제 PostgreSQL로 테스트한다.
- **Alternatives considered**: H2 메모리 DB(PostgreSQL 전용 문법 불일치), E2E 브라우저 테스트(일정상 2차).

## R-11. 배포

- **Decision**: Oracle Cloud Always Free 서버 1대 + Docker Compose(Nginx, Spring Boot, PostgreSQL 17).
  Nginx가 프론트엔드 정적 파일과 `/uploads`를 직접 서빙하고 `/api`만 Spring Boot로 넘긴다.
  `client_max_body_size 6m`. 막히면 무료 PaaS 조합으로 바꾼다.
- **Rationale**: 요구사항 5장·8장, API 명세 11.1의 주의 사항 그대로다.
- **Alternatives considered**: 문서에 이미 대안(PaaS 조합)이 정해져 있다.
