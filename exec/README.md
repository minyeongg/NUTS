# 포팅 매뉴얼

SSAFY 15기 자율프로젝트 서울 2반 A201 · 모바일 매니퓰레이터 기반 스마트팩토리 설비 유지보수 시스템

기준: `develop` 브랜치 커밋 `93c5259` (2026-11-18)

| # | 문서 | 내용 |
| --- | --- | --- |
| 1 | [빌드·배포 매뉴얼](01_build_deploy.md) | 제품·버전(JVM, 웹서버, WAS, IDE), clone 뒤 빌드·실행·배포 순서, 환경 변수, 배포할 때 알아 둘 것, DB 접속 정보와 설정 파일 목록 |
| 2 | [외부 서비스](02_external_services.md) | SSAFY GitLab OAuth(로그인), EC2, Mattermost, Jira, Claude API 등 가입·설정에 필요한 정보 |
| 3 | [DB 덤프](03_db_dump/README.md) | `03_db_dump/a201_dump.sql` 과 복원 방법 |
| 4 | [시연 시나리오](04_demo_scenario.md) | 시연 순서에 따른 화면별 조작과 확인할 것 |

## 확인한 것 (2026-11-18)

| 무엇 | 결과 |
| --- | --- |
| `docker build backend` (서버 배포와 같은 명령) | 성공. Temurin 21.0.13, Spring Boot 4.1.1, Tomcat 11.0.24 |
| 빌드한 백엔드를 빈 PostgreSQL 17 + EMQX 5.8.9 에 붙여 실행 | Flyway `V1` ~ `V13` 적용, `/health` `UP` |
| 덤프를 새 DB에 복원한 뒤 백엔드 실행 | `Successfully validated 13 migrations`, `/health` `UP` |
| 관제 화면 `npm ci` + `npm run build -- --base=/dev/` (`VITE_DATA_SOURCE=api`) | 성공 |

서버(EC2)에 접속해서 확인한 것은 없다. 서버 쪽 내용은 저장소의 `infra/` 파일과 문서를 옮긴 것이다.

## 비밀 값

이 폴더에는 키, 토큰, 비밀번호가 없다. 실제 값은 서버의 `infra/app/.env.dev`(운영은 `.env.prod`)와 Jenkins Credentials 에 있다. 키 이름과 만드는 방법만 적었다.
