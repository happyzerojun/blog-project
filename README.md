<div align="center">
  <img width="160" height="160" alt="기록 노트 캐릭터" src="images/logo.png" />
  <h1>blog-project</h1>
  <p><strong>멀티유저 블로그 플랫폼 OwnLog(온로그)의 요구사항, 설계, 부하 측정 기록과 기술 블로그 글 원고를 모은 저장소입니다.</strong></p>
  <p>이 저장소에는 애플리케이션 코드가 없습니다. 기획·설계 문서, Spec Kit 산출물, 배포 부하 측정, 티스토리 글 HTML을 둡니다.<br/>
  운영 주소는 <a href="https://ownlog.java21.net">https://ownlog.java21.net</a>입니다.</p>
  <p>기록 기간 : 2026.10.01 ~ 2026.11.05 (요구사항 작성일과 부하 측정일 기준)</p>
</div>

## 개요

OwnLog는 누구나 가입해 `/@아이디` 블로그를 갖고, 마크다운으로 글을 쓰고, 댓글·좋아요·북마크·신고를 할 수 있는 블로그 서비스입니다. 이 저장소는 그 서비스를 만드는 과정의 문서와 기록을 담습니다.

- 요구사항과 설계(ERD, API)를 먼저 확정하고 구현하는 순서로 진행했습니다. 규칙은 [`claude_md.md`](claude_md.md)와 Spec Kit 헌법(`.specify/memory/constitution.md`)에 있습니다.
- 4명의 개인 블로그 요구사항(MyBlog, OwnLog, 끄적, Ylog)을 비교해 공통 기능을 정리한 문서가 있습니다.
- 운영 서버의 블루-그린 배포를 외부에서 측정한 기록이 있습니다.
- 개발하며 정리한 기술 글 원고(티스토리 HTML) 6편이 있습니다.

## 구성

### OwnLog 설계

| 항목 | 내용 |
|---|---|
| 서비스 | 멀티유저 블로그. MVP는 1인 1블로그(DB는 1:N 구조) |
| 사용자 | 비회원(공개 글 조회·검색), 회원(글 작성, 임시저장, 댓글, 좋아요, 북마크, 신고, 계정 관리). 관리자는 2차 개발 |
| 설계 기준 | Java 21, Spring Boot REST API, React(Vite), PostgreSQL 17, JWT(액세스 토큰) |
| 스펙 | 사용자 스토리 10개, 기능 요구사항 FR-001~FR-050 (`specs/001-ownlog-mvp/spec.md`) |

### 배포 부하 측정

운영 서버의 블루-그린 전환 중에도 요청이 끊기지 않는지 외부 PC에서 쟀습니다.

| 조건 | 값 |
|---|---|
| 대상 | 로그인 없이 조회되는 `/api/topics`, `/`를 번갈아 GET |
| 부하 | 초당 15건, 타임아웃 5초, 개발자 PC(외부망)에서 측정 |
| 실패 기준 | 5xx, 연결 실패, 타임아웃 |
| 측정 구간 | 전환 3회(blue에서 green, green에서 blue, blue에서 green) |
| 결과 | 요청 20,173건, 실패 0, p95 0.34~0.42초 |

- 프록시를 처음 설치한 회차(0회차)에서는 502 5건이 있었고, 측정 합계에서 제외했습니다.
- 2회차는 배포 종료 3분 30초 뒤 측정 PC의 네트워크가 끊겨 그 이전 구간만 집계했습니다.
- 공용 서버에서 포트가 다른 사용자와 겹쳐 블루-그린 전환이 되지 않았고, 사용 중이 아닌 포트 대역으로 분리해 해결했습니다.
- 회차별 표는 [`loadtest/results/SUMMARY.md`](loadtest/results/SUMMARY.md), 서버 포트 확인 기록은 [`loadtest/server-ports-2026-11-04.md`](loadtest/server-ports-2026-11-04.md)에 있습니다.

### 티스토리 글 원고

| 파일 | 주제 |
|---|---|
| `2026-11-06-zero-downtime-deploy-tistory.html` | 무중단 배포: readiness, graceful shutdown, 배포 전략 비교, DB 변경 나누기 |
| `2026-11-10-ollama-local-llm-test-tistory.html` | Ollama로 로컬 LLM 테스트하기: 배관 테스트와 품질 테스트 |
| `2026-11-27-restclient-pool-tistory.html` | RestTemplate deprecated와 RestClient 전환, HTTP 클라이언트 풀 |
| `2026-12-04-lock-contention-retry-storm-tistory.html` | 락 경합과 재시도 폭주 |
| `2026-12-11-secret-rotation-hikari-tistory.html` | 설정 파일의 비밀값 분리와 Hikari 풀의 비밀번호 변경 |
| `tistory-413-backup.html` | 소프트 삭제와 개인정보, 탈퇴 트랜잭션, 서버 응답 마스킹 |

## Tech Stacks

설계 문서(`specs/001-ownlog-mvp/plan.md`)에 정한 스택입니다.

| 구분 | 기술 스택 |
|---|---|
| **Frontend** | ![React](https://img.shields.io/badge/React_19-61DAFB?style=flat&logo=react&logoColor=black) ![Vite](https://img.shields.io/badge/Vite-646CFF?style=flat&logo=vite&logoColor=white) ![React Router](https://img.shields.io/badge/React_Router-CA4245?style=flat&logo=reactrouter&logoColor=white) ![TanStack Query](https://img.shields.io/badge/TanStack_Query-FF4154?style=flat&logo=reactquery&logoColor=white) ![Vitest](https://img.shields.io/badge/Vitest-6E9F18?style=flat&logo=vitest&logoColor=white) |
| **Backend** | ![Java](https://img.shields.io/badge/Java_21-007396?style=flat&logo=openjdk&logoColor=white) ![Spring Boot](https://img.shields.io/badge/Spring_Boot_4-6DB33F?style=flat&logo=springboot&logoColor=white) ![Spring Security](https://img.shields.io/badge/Spring_Security-6DB33F?style=flat&logo=springsecurity&logoColor=white) ![JWT](https://img.shields.io/badge/JWT-000000?style=flat&logo=jsonwebtokens&logoColor=white) ![JUnit5](https://img.shields.io/badge/JUnit5-25A162?style=flat&logo=junit5&logoColor=white) ![Testcontainers](https://img.shields.io/badge/Testcontainers-2496ED?style=flat&logo=docker&logoColor=white) |
| **Database** | ![PostgreSQL](https://img.shields.io/badge/PostgreSQL_17-4169E1?style=flat&logo=postgresql&logoColor=white) ![Flyway](https://img.shields.io/badge/Flyway-CC0200?style=flat&logo=flyway&logoColor=white) |
| **Infrastructure** | ![Docker](https://img.shields.io/badge/Docker_Compose-2496ED?style=flat&logo=docker&logoColor=white) ![GitHub Actions](https://img.shields.io/badge/GitHub_Actions-2088FF?style=flat&logo=githubactions&logoColor=white) |
| **작업 도구** | ![Spec Kit](https://img.shields.io/badge/Spec_Kit-000000?style=flat) ![Claude Code](https://img.shields.io/badge/Claude_Code-D97757?style=flat&logo=claude&logoColor=white) |

## 디렉터리 구조

```
요구사항.md               OwnLog 요구사항 명세서 (MVP)
요구사항-공통.md          4개 블로그 요구사항의 공통 기능 초안
요구사항-비교표.md        4개 요구사항 문서 비교
docs/
  ERD.md                  데이터베이스 설계
  API명세서.md            REST API 명세
  legal/                  이용약관, 개인정보 처리 안내
specs/001-ownlog-mvp/     Spec Kit 산출물 (spec, plan, research, data-model, tasks, quickstart, contracts, checklists)
loadtest/                 블루-그린 배포 부하 측정 스크립트와 결과
.specify/, .claude/skills/  Spec Kit 설정과 스킬
docker-compose.yml        로컬 PostgreSQL 17
claude_md.md              Claude Code 작업 지침
2026-*-tistory.html, tistory-413-backup.html   티스토리 글 원고
```

## 실행 방법

로컬 데이터베이스는 `docker-compose.yml`로 띄웁니다. 비밀번호는 `.env`에 `DB_PASSWORD`로 넣고 커밋하지 않습니다.

```bash
echo 'DB_PASSWORD=<값>' > .env
docker compose up -d      # PostgreSQL 17 (시간대 Asia/Seoul, 데이터는 볼륨에 유지)
```

부하 측정 스크립트는 조회 요청만 보냅니다. `RATE`는 20 이하만 받습니다.

```bash
RATE=15 DURATION=600 OUT=loadtest/results/run1.csv bash loadtest/bg-probe.sh
```

- `loadtest/measure-run.sh <회차 이름>`은 부하를 켠 채 배포 워크플로를 한 번 실행하고 결과를 모읍니다. GitHub CLI(`gh`)가 필요합니다.

## 문서

- [요구사항](요구사항.md) · [공통 요구사항 초안](요구사항-공통.md) · [비교표](요구사항-비교표.md)
- [ERD](docs/ERD.md) · [API 명세서](docs/API명세서.md)
- [스펙](specs/001-ownlog-mvp/spec.md) · [계획](specs/001-ownlog-mvp/plan.md) · [작업 목록](specs/001-ownlog-mvp/tasks.md) · [빠른 시작](specs/001-ownlog-mvp/quickstart.md)
- [이용약관](docs/legal/terms.md) · [개인정보 처리 안내](docs/legal/privacy.md)
- [부하 측정 요약](loadtest/results/SUMMARY.md)
