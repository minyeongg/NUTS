# 1. 빌드·배포 매뉴얼

GitLab에서 소스를 clone 한 뒤 빌드하고 배포하는 방법을 적는다.
기준은 `develop` 브랜치 커밋 `93c5259`(2026-11-18)다. 명령은 저장소 최상위에서 실행한다.

- [1.1 구성과 버전](#11-구성과-버전)
- [1.2 clone](#12-clone)
- [1.3 로컬(개발 PC)에서 실행](#13-로컬개발-pc에서-실행)
- [1.4 서버(EC2) 배포](#14-서버ec2-배포)
- [1.5 환경 변수](#15-환경-변수)
- [1.6 배포할 때 알아 둘 것](#16-배포할-때-알아-둘-것)
- [1.7 DB 접속 정보와 설정 파일 목록](#17-db-접속-정보와-설정-파일-목록)
- [1.8 서버 밖 장치 (관제 PC·로봇·펌웨어·AI)](#18-서버-밖-장치-관제-pc로봇펌웨어ai)

---

## 1.1 구성과 버전

### 무엇이 어디서 도는가

```text
 브라우저(운영자) ──https──┐
 로봇 RPi5 ──wss(MQTT)────┤                  ┌─ /dev/api, /dev/ws ─▶ backend (Spring Boot) ─▶ PostgreSQL
 관제 PC 게이트웨이 ──────┼─▶ Caddy :443 ───┼─ /dev/mqtt ─────────▶ EMQX ◀── tcp 1883 ── backend
   (wss MQTT + https)      │   (EC2)         ├─ /dev/* ───────────▶ 관제 화면 정적 파일
 GitLab·Mattermost 웹훅 ──┘                  ├─ /dev/bot ─────────▶ 수정 요청 봇 ─▶ 봇 DB·Redis
                                             └─ /jenkins ─────────▶ Jenkins
```

운영(prod)은 `/dev` 를 뺀 같은 경로다 (`/api`, `/ws`, `/mqtt`, `/bot`, `/`).

### 서버에서 도는 것 (EC2, 모두 Docker 컨테이너)

| 구성 | 제품·버전 | 근거 파일 |
| --- | --- | --- |
| JVM | Eclipse Temurin 21 (빌드 `eclipse-temurin:21-jdk`, 실행 `eclipse-temurin:21-jre`) | `backend/Dockerfile` |
| WAS | Spring Boot 4.1.1 내장 Tomcat 11.0.24, 포트 8080 | `backend/build.gradle` |
| 빌드 도구 | Gradle 9.8.1 (Gradle Wrapper) | `backend/gradle/wrapper/gradle-wrapper.properties` |
| 웹서버·리버스 프록시 | Caddy 2 (`caddy:2`), 80·443, HTTPS 인증서 자동 발급 | `infra/docker-compose.yml`, `infra/caddy/Caddyfile` |
| DB | PostgreSQL 17 (`postgres:17-alpine`) | `infra/app/compose.yml` |
| DB 마이그레이션 | Flyway 12.4.0 | `backend/src/main/resources/db/migration/` |
| 주요 라이브러리 | Spring Framework 7.0.9, Spring Security 7.1.1, Hibernate 7.4.5, PostgreSQL JDBC 42.7.13, Spring Integration MQTT 7.1.1 + Paho MQTT v5 1.2.5, springdoc-openapi 3.1.1 | `backend/build.gradle` (버전은 빌드한 jar 에서 확인) |
| MQTT 브로커 | EMQX 5.8.9 (`emqx/emqx:5.8.9`) | `infra/app/compose.yml`, `infra/app/emqx/` |
| 관제 화면 | React 19, TypeScript 5.8, Vite 6. 빌드는 `node:22-alpine` | `frontend/package.json`, `infra/deploy/deploy.sh` |
| CI/CD | Jenkins LTS (`jenkins/jenkins:lts` + ruff 0.12.0, gitleaks 8.30.1, uv 0.12.5) | `infra/jenkins/Dockerfile` |
| 수정 요청 봇 | Python 3.13 (`python:3.13-slim`), FastAPI, uvicorn, uv 0.12.5 | `bot/Dockerfile`, `bot/pyproject.toml` |
| 봇 DB·큐 | PostgreSQL 17 + pgvector (`pgvector/pgvector:pg17`), Redis 7 (`redis:7-alpine`) | `infra/app/compose.yml` |

- 서버 OS는 SSAFY가 준 EC2(Ubuntu, 사용자 `ubuntu`, 4코어·메모리 15GB)이고 도메인은 `k15a201.p.ssafy.io` 다.
- 서버에는 Docker, Docker Compose 플러그인, git 만 깔려 있으면 된다. JDK·Node 는 컨테이너 안에서 쓴다.

### JVM·컨테이너 설정 값

| 대상 | 값 | 어디에 |
| --- | --- | --- |
| 백엔드 실행 | `java -jar /app/app.jar` (JVM 옵션 없음, 힙은 JVM 기본값) | `backend/Dockerfile` |
| 백엔드 컨테이너 | 메모리 상한 1g, `TZ=Asia/Seoul`, 실행 사용자 `app`(root 아님) | `infra/app/compose.yml`, `backend/Dockerfile` |
| Jenkins | `JAVA_OPTS=-Xmx2g`, `JENKINS_OPTS=--prefix=/jenkins`, 메모리 상한 3g, CPU 2 | `infra/docker-compose.yml` |
| Jenkins 안 Gradle | `GRADLE_OPTS=-Dorg.gradle.jvmargs=-Xmx512m` | `infra/Jenkinsfile` |
| EMQX | 메모리 상한 512m | `infra/app/compose.yml` |
| 봇 API / 워커 / Redis | 메모리 상한 256m / 1g / 128m | `infra/app/compose.yml` |

### 개발 PC

| 항목 | 버전 | 비고 |
| --- | --- | --- |
| IDE (백엔드) | IntelliJ IDEA 2026.1.4 | |
| IDE (프런트·그 밖) | Visual Studio Code 1.143.0 | |
| JDK | 21 | `build.gradle` 의 toolchain 이 21 을 요구한다. Gradle 을 다른 JDK 로 실행해도 컴파일은 설치된 JDK 21 로 한다 |
| Node.js / npm | 22 이상 (서버 빌드 22, 개발 PC 24.18.0 / npm 11.16.0) | |
| Docker Desktop | Docker 29.6.2, Compose v5.3.1 | 로컬 DB·브로커와 백엔드 테스트(Testcontainers)에 필요 |
| Python / uv | Python 3.12 이상, uv 0.12.5 | 봇, 설비 게이트웨이 |
| 검사 도구 | ruff, gitleaks, pytest | `make check` 가 쓴다 |

IDE 버전은 백엔드 개발 PC에 깔린 값이다.

---

## 1.2 clone

```bash
GIT_LFS_SKIP_SMUDGE=1 git clone -b develop https://lab.ssafy.com/s15-final/S15P31A201.git
```

```bash
cd S15P31A201
```

```bash
git config core.hooksPath .githooks
```

- `GIT_LFS_SKIP_SMUDGE=1` 은 CAD 파일(Git LFS, 수백 MB)을 받지 않게 한다. 빌드에는 필요 없다.
- 브랜치: `develop`(최종 병합), `release`(운영). `main` 은 쓰지 않는다.

| 폴더 | 내용 |
| --- | --- |
| `backend/` | 작업 관리 서버 (Spring Boot) |
| `frontend/` | 관제 화면 (React) |
| `infra/` | 서버 구성 (Caddy, Jenkins, 환경별 compose, 배포 스크립트) |
| `bot/` | 수정 요청 봇 (팀 내부 도구) |
| `equipment/gateway/` | 설비 게이트웨이 (관제 PC) |
| `robot/` | 로봇 ROS 2 패키지, Pi 배포 스크립트, 시뮬레이션 |
| `firmware/`, `interfaces/` | NUCLEO 펌웨어, MCU 메시지 정의 |
| `ai/` | 모방학습(ACT) 학습 스크립트와 기록 |
| `Docs/` | 기획서, 요구사항, 명세(`Docs/spec/`) |

---

## 1.3 로컬(개발 PC)에서 실행

### 백엔드

1. DB와 브로커를 띄운다 (PostgreSQL 5432, EMQX 1883·8083·18083).

```bash
cd backend
```

```bash
docker compose up -d
```

2. 백엔드를 실행한다. 로컬에는 GitLab OAuth 앱이 없으므로 개발용 로그인을 켠다.

```bash
AUTH_DEV_LOGIN=true INITIAL_ADMIN_GITLAB_USERNAME=<내 GitLab username> ./gradlew bootRun
```

Windows 명령 프롬프트는 `set AUTH_DEV_LOGIN=true` 처럼 변수를 먼저 넣고 `gradlew.bat bootRun` 을 쓴다.

3. `http://localhost:8080/health` 응답에 `"status":"UP"` 이 있으면 정상이다.

- 백엔드까지 컨테이너로 띄우려면 `docker compose --profile app up -d --build`
- jar 만 만들려면 `./gradlew bootJar -x test` → `backend/build/libs/app.jar`
- 테스트: `./gradlew test` (Testcontainers 가 PostgreSQL·EMQX 를 띄우므로 Docker 가 켜져 있어야 한다)

### 관제 화면

```bash
cd frontend
```

```bash
npm ci
```

| 모드 | 명령 | 로그인 |
| --- | --- | --- |
| mock (백엔드 없이) | `npm run dev` | 처음부터 로그인한 상태 |
| 로컬 백엔드 | `VITE_DATA_SOURCE=api VITE_DEV_LOGIN=true npm run dev` | 등록된 GitLab username 으로 개발용 로그인 |
| dev 서버 데이터 | `VITE_DATA_SOURCE=api VITE_PROXY_TARGET=https://k15a201.p.ssafy.io/dev npm run dev` | `frontend/README.md` 'dev 서버에 붙이기' |

화면은 `http://localhost:5173` 이다. 개발 서버가 `/api`, `/ws` 를 `http://localhost:8080` 으로 넘긴다 (`frontend/vite.config.ts`).

### 전체 검사

```bash
make check
```

make 가 없으면 `sh scripts/check.sh`. gitleaks, ruff, pytest, 노트북 출력 검사와 파트별 검사(`scripts/check.d/*.sh`: backend, bot, equipment, firmware, frontend, robot)를 돌린다.

---

## 1.4 서버(EC2) 배포

### 브랜치와 환경

| 브랜치 | Jenkins 잡 | 하는 일 | 공개 경로 |
| --- | --- | --- | --- |
| `develop` | `a201-server` | 검사 → 백엔드 빌드 → 테스트. **배포하지 않는다** | - |
| `develop` | `a201-dev-deploy` | "지금 빌드" 버튼을 눌렀을 때만 dev 환경에 배포 | `/dev/*` |
| `release` | `a201-server` | 검사 → 빌드 → 테스트 → 운영 환경에 배포 | `/` |
| - | `a201-backup` | 매일 새벽 4시대 DB 백업 | - |

- 시연과 검증은 **dev 환경**(`https://k15a201.p.ssafy.io/dev/`)에서 한다 (`Docs/spec/mvp-scenario.md` 2.1).
- `release` 브랜치는 2026-10-26 뒤로 갱신하지 않았다. 운영 환경 준비(`.env.prod`)는 `infra/README.md` '남은 일'에 있다.

### 서버 폴더

| 경로 | 내용 |
| --- | --- |
| `~/S15P31A201` | 저장소. 항상 `develop`. 공용 설정(`infra/`)은 여기 것을 쓴다 |
| `~/S15P31A201/infra/app/.env.dev`, `.env.prod` | 환경별 비밀 값 (git 밖, 권한 600) |
| `~/S15P31A201/infra/app/.deployed-dev`, `.deployed-prod` | 지금 배포된 커밋 (롤백 때 쓴다) |
| `~/a201-build/dev`, `prod`, `test` | 배포·테스트할 커밋을 체크아웃하는 작업 폴더 (git worktree) |
| `~/a201-web/dev`, `prod` | 관제 화면 빌드 결과. Caddy 가 내보낸다 |
| `~/a201-backup` | DB 백업 (7일 보관) |

### 처음 한 번: 서버 준비

1. 저장소를 받고 공용 구성(Caddy, Jenkins)을 띄운다. clone 에는 GitLab 읽기 전용 토큰을 쓴다.

```bash
GIT_LFS_SKIP_SMUDGE=1 git clone -b develop https://lab.ssafy.com/s15-final/S15P31A201.git ~/S15P31A201
```

```bash
cd ~/S15P31A201 && git config credential.helper store && chmod 600 ~/.git-credentials
```

```bash
cd ~/S15P31A201/infra && docker compose up -d --build
```

2. 환경 파일을 만들고 값을 채운다 ([1.5](#15-환경-변수)).

```bash
cd ~/S15P31A201/infra && cp app/.env.example app/.env.dev && chmod 600 app/.env.dev
```

3. 배포 전용 SSH 키를 만든다. 개인키는 Jenkins Credentials 에만 등록하고 서버에서는 지운다.

```bash
ssh-keygen -t ed25519 -N "" -C jenkins-deploy -f ~/jenkins-deploy
```

`~/.ssh/authorized_keys` 에 공개키를 아래 형식으로 한 줄 넣는다. 이 키로는 `deploy.sh` 만 실행된다.

```text
command="bash /home/ubuntu/S15P31A201/infra/deploy/deploy.sh",no-port-forwarding,no-agent-forwarding,no-X11-forwarding,no-pty ssh-ed25519 AAAA... jenkins-deploy
```

4. Jenkins(`https://<도메인>/jenkins`)를 설정한다.

| Credentials ID | 종류 | 값 |
| --- | --- | --- |
| `ec2-deploy` | SSH Username with private key | 사용자 `ubuntu`, 3번의 개인키 |
| `mm-webhook` | Secret text | Mattermost Incoming Webhook URL |
| (자유) | Username with password | GitLab 아이디 + 읽기 전용 토큰 |

| 잡 | 종류 | Script Path | 설정 |
| --- | --- | --- | --- |
| `a201-server` | Multibranch Pipeline | `infra/Jenkinsfile` | 브랜치 필터 `develop release` |
| `a201-dev-deploy` | Pipeline (SCM, `*/develop`) | `infra/Jenkinsfile.dev-deploy` | 빌드 트리거 없음 |
| `a201-backup` | Pipeline (SCM, `*/develop`) | `infra/Jenkinsfile.backup` | 처음 한 번 손으로 실행 |

5. GitLab 저장소 → Settings → Webhooks 에 push 알림을 건다 (없으면 Jenkins 가 5분마다 확인한다).
   `https://<도메인>/jenkins/git/notifyCommit?url=https://lab.ssafy.com/s15-final/S15P31A201.git&token=<Jenkins notifyCommit 토큰>`

자세한 화면 순서는 `infra/README.md` 에 있다.

### 배포

Jenkins `a201-dev-deploy` 의 "지금 빌드"를 누른다. 서버에서 직접 하려면:

```bash
bash ~/S15P31A201/infra/deploy/deploy.sh dev <커밋 해시>
```

`deploy.sh` 가 하는 일 (`infra/deploy/deploy.sh`):

1. 커밋을 `~/a201-build/dev` 에 체크아웃한다.
2. 이미지를 빌드한다: `docker build -t a201-backend:<해시> backend`, `docker build -t a201-bot:<해시> bot`
3. `docker compose -p a201-dev --env-file app/.env.dev -f app/compose.yml up -d --remove-orphans` 로 컨테이너를 바꾼다.
4. `http://127.0.0.1:<BACKEND_HOST_PORT>/health`, `<BOT_HOST_PORT>/health` 를 최대 90초 확인한다. 실패하면 이전 커밋 태그로 되돌린다.
5. 관제 화면을 `node:22-alpine` 에서 빌드해 `~/a201-web/dev` 에 둔다 (`VITE_DATA_SOURCE=api`, dev 는 `--base=/dev/`).
6. dev 배포면 서버 저장소를 `git pull` 하고 Caddy 설정을 다시 읽는다.
7. 이미지는 최근 5개만 남긴다.

DB 스키마는 백엔드가 뜰 때 Flyway 가 맞춘다. 따로 실행할 SQL 은 없다.

### 배포 확인

```bash
curl https://k15a201.p.ssafy.io/dev/health
```

응답에 `"status":"UP"` 이 있으면 백엔드가 떴다. 그 뒤 `https://k15a201.p.ssafy.io/dev/` 에서 GitLab 로그인 → 상단에 "연결됨"이 보이면 끝이다.

```bash
docker exec a201-dev-emqx-1 emqx ctl clients list
```

백엔드(`backend-dev`)가 브로커에 붙어 있는지 본다.

### 처음 배포한 뒤 넣을 데이터

마이그레이션에는 초기 데이터가 없다. 아래 둘을 넣어야 시연 흐름이 돈다.

| 무엇 | 방법 |
| --- | --- |
| 첫 관리자 | `.env` 의 `INITIAL_ADMIN_GITLAB_USERNAME`. 서버가 뜰 때 활성 관리자가 없으면 이 GitLab username 으로 `ADMIN` 계정을 만든다 |
| 운영자 계정 | 관리자가 `POST /api/users` `{"gitlab_username": "...", "display_name": "...", "role": "OPERATOR"}` (API 명세 9.4) |
| 설비 | 관리자가 `POST /api/equipment` `{"id": "eq-lin-01", "name": "리드 스크류 이송축", "location": "A 구역"}` (API 명세 6.3) |

관리 화면은 없다. dev 는 `https://k15a201.p.ssafy.io/dev/swagger-ui/index.html` 에서 로그인한 채로 부를 수 있다 (`SWAGGER_ENABLED=true`).
체결 볼트와 비트(`eq-lin-01` / `eq-lin-01-b01` / `SKT8`)는 DB가 아니라 `backend/src/main/resources/application.yml` 의 `a201.bolts` 에 있다.

---

## 1.5 환경 변수

값은 저장소에 없다. 키 목록은 `infra/app/.env.example`(서버), `backend/.env.example`(로컬)에 있다.

### 빌드할 때

| 대상 | 변수·인자 | 값 | 설명 |
| --- | --- | --- | --- |
| 백엔드 | 없음 | - | 빌드에는 환경 변수가 필요 없다. 모든 값은 실행할 때 읽는다 |
| 관제 화면 | `VITE_DATA_SOURCE` | `api` | **꼭 넣는다.** 없으면 화면 안의 예시 데이터(mock)로 빌드된다 |
| 관제 화면 | `--base` | dev `/dev/`, 운영 없음 | 화면이 올라가는 경로. API 도 "화면 주소 + `/api`" 로 부른다 |
| 관제 화면 | `VITE_TELEOP_SOURCE` | (비움) | `rosbridge` 면 원격 조작이 서버를 거치지 않고 로봇에 바로 붙는다 (작업대 시험용) |
| 관제 화면 | `VITE_DEV_LOGIN` | (비움) | `true` 면 개발용 로그인 입력칸이 보인다. 서버 빌드에는 넣지 않는다 |
| 관제 화면 | `VITE_ROBOT_VIDEO_TYPE`, `VITE_CAMERA_SOURCE`, `VITE_ROBOT_VIDEO_URL`, `VITE_CAMERA_FRONT_TOPIC`, `VITE_ROSBRIDGE_URL`, `VITE_PROXY_TARGET` | (비움) | 개발 서버(`npm run dev`)에서 로봇에 바로 붙을 때만 쓴다 (`frontend/README.md`) |
| Jenkins | `GRADLE_OPTS` | `-Dorg.gradle.jvmargs=-Xmx512m` | Jenkins 컨테이너 메모리 안에서 Gradle 을 돌린다 |
| Jenkins·서버 | `GIT_LFS_SKIP_SMUDGE` | `1` | CAD 파일을 받지 않는다 |

서버 dev 배포의 화면 빌드 명령은 `VITE_DATA_SOURCE=api npm ci && npm run build -- --base=/dev/` 와 같다. 결과물은 `frontend/dist/` 다.

Windows Git Bash 에서 직접 빌드하면 `--base=/dev/` 가 `/Program Files/Git/dev/` 로 바뀐다. 앞에 `MSYS_NO_PATHCONV=1` 을 붙인다 (서버는 리눅스 컨테이너라 해당 없음).

### 실행할 때: 서버 `infra/app/.env.dev` (운영은 `.env.prod`)

| 키 | dev 값 (예) | 설명 |
| --- | --- | --- |
| `APP_ENV` | `dev` | `dev` 또는 `prod`. 컨테이너 별칭(`backend-dev`)과 MQTT 클라이언트 ID 에 쓰인다 |
| `DB_NAME`, `DB_USERNAME` | `a201`, `a201` | PostgreSQL DB 이름·사용자 |
| `DB_PASSWORD` | (비밀) | 환경마다 다르게 |
| `BACKEND_HOST_PORT`, `BOT_HOST_PORT` | `18080`, `18090` | 호스트 안에서 헬스체크용으로 여는 포트. 운영은 `18081`, `18091` |
| `MQTT_BACKEND_PASSWORD` | (비밀) | 브로커의 백엔드 계정(`backend`) 비밀번호. 없으면 배포가 시작되지 않는다 |
| `MQTT_ROBOT_PASSWORDS` | `mm-01:(비밀)` | 로봇 계정 목록. 계정 이름 = 로봇 ID |
| `MQTT_EQUIPMENT_PASSWORDS` | `eq-lin-01:(비밀)` | 설비 게이트웨이 계정 목록. 계정 이름 = 설비 ID |
| `MQTT_DASHBOARD_PASSWORD` | (비밀) | EMQX 대시보드 admin 비밀번호. 없으면 배포가 시작되지 않는다 |
| `GITLAB_OAUTH_CLIENT_ID`, `GITLAB_OAUTH_CLIENT_SECRET` | (비밀) | SSAFY GitLab OAuth 앱 ([2장](02_external_services.md)). 비우면 GitLab 로그인이 꺼진다 |
| `GITLAB_OAUTH_REDIRECT_URI` | `https://k15a201.p.ssafy.io/dev/api/auth/oauth2/code/gitlab` | GitLab 앱에 적은 값과 같아야 한다 |
| `INITIAL_ADMIN_GITLAB_USERNAME` | (GitLab username) | 첫 관리자 |
| `AUTH_SUCCESS_URL`, `AUTH_FAILURE_URL` | `/dev/`, `/dev/login` | 로그인 뒤 돌아갈 화면. 운영은 `/`, `/login` |
| `AUTH_COOKIE_PATH`, `SESSION_COOKIE_NAME` | `/dev`, `A201_DEV_SESSION` | 운영은 `/`, `A201_SESSION` |
| `EQUIPMENT_DEVICE_KEYS` | `eq-lin-01:(SHA-256 해시)` | 설비 게이트웨이 장치 키의 해시. 원문은 게이트웨이에만 둔다 |
| `OPERATOR_APPROVAL_REQUIRED` | `false` (시연) | `true` 면 정비 전에 운영자 승인을 기다린다. **시연은 `false`** |
| `ROBOT_VIDEO_URL` | `http://<로봇 주소>:8080` | 로봇 web_video_server 주소. 서버가 로봇에 닿지 못하면 비운다 (영상 API 503) |
| `ROBOT_VIDEO_FRONT_TOPIC` | `/head_camera/image_raw` | 머리 카메라 ROS 토픽 |
| `ROBOT_VIDEO_TYPE` | `ros_compressed` (실물 Pi) | 비우면 `mjpeg` |
| `SWAGGER_ENABLED`, `SWAGGER_PATH_PREFIX` | `true`, `/dev` | API 문서 화면. 운영은 `false`, 빈 값 |
| `BOT_DB_PASSWORD`, `BOT_ACTION_SECRET`, `GITLAB_WEBHOOK_SECRET` | (비밀) | 봇. 각각 다른 무작위 값 |
| `BOT_PUBLIC_URL` | `https://k15a201.p.ssafy.io/dev/bot` | 봇의 바깥 주소 |
| `MATTERMOST_COMMAND_TOKEN`, `MATTERMOST_URL`, `MATTERMOST_WEBHOOK_URL` | (비밀) | 봇 ↔ Mattermost |
| `JIRA_URL`, `JIRA_EMAIL`, `JIRA_API_TOKEN`, `JIRA_ISSUE_TYPE`, `JIRA_PARENT`, `BOT_JIRA_POLL_SECONDS` | `https://ssafy.atlassian.net`, (비밀), … | 봇 ↔ Jira. 비우면 이슈를 만들지 않는다 |
| `GITLAB_TOKEN` | (비밀) | 봇의 MR 조회용 읽기 전용 토큰 |
| `ANTHROPIC_API_KEY`, `BOT_LLM_MODEL`, `BOT_LLM_EFFORT` | (비밀), `claude-opus-5-5`, `low` | 봇의 요청 정리. 비우면 규칙 기반으로 동작한다 |

비밀 값 만드는 법

| 값 | 명령 |
| --- | --- |
| MQTT 비밀번호 | `openssl rand -hex 24` (쉼표·콜론을 쓰지 않는다) |
| 봇 비밀 값, 웹훅 Secret | `openssl rand -hex 32` (`-base64` 는 `/` 가 섞여 DB 주소가 깨진다) |
| 설비 장치 키 | 키 `openssl rand -hex 32`, 서버에 넣을 해시 `printf '%s' "키" \| sha256sum \| cut -d' ' -f1` |

### 실행할 때: 백엔드가 읽는 변수

`infra/app/compose.yml` 이 위 `.env` 값을 아래 이름으로 백엔드에 넘긴다. 기본값은 `backend/src/main/resources/application.yml` 에 있다.

| 변수 | 기본값 | 설명 |
| --- | --- | --- |
| `DB_HOST`, `DB_PORT`, `DB_NAME`, `DB_USERNAME`, `DB_PASSWORD` | `localhost`, `5432`, `a201`, `a201`, `a201` | DB 접속. 서버는 `DB_HOST=postgres` |
| `SERVER_PORT` | `8080` | |
| `MQTT_URL`, `MQTT_CLIENT_ID`, `MQTT_USERNAME`, `MQTT_PASSWORD` | `tcp://localhost:1883`, `backend-local`, (비움), (비움) | 서버는 `tcp://emqx:1883`, `backend-{환경}`, `backend` |
| `ROBOT_ID` | `mm-01` | 이 서버가 상대하는 로봇. 브로커 계정·관제 화면의 로봇 ID 와 같아야 한다 |
| `OPERATOR_APPROVAL_REQUIRED` | `true` | |
| `CONTROL_ALLOWED_ORIGINS` | (비움) | `/ws/control` 을 받을 다른 출처. 비우면 같은 출처만 |
| `GITLAB_CLIENT_ID`, `GITLAB_CLIENT_SECRET`, `GITLAB_REDIRECT_URI`, `GITLAB_BASE_URL` | (비움), (비움), (비움), `https://lab.ssafy.com` | |
| `INITIAL_ADMIN_GITLAB_USERNAME` | (비움) | |
| `AUTH_DEV_LOGIN` | `false` | 개발용 로그인. **서버에서는 켜지 않는다** |
| `AUTH_SUCCESS_URL`, `AUTH_FAILURE_URL`, `AUTH_COOKIE_PATH`, `AUTH_COOKIE_SECURE`, `SESSION_COOKIE_NAME` | `/`, `/login`, `/`, `true`, `A201_SESSION` | |
| `EQUIPMENT_DEVICE_KEYS` | (비움) | 비우면 진동 요약·이상 이벤트를 받지 않는다 |
| `ROBOT_VIDEO_URL`, `ROBOT_VIDEO_FRONT_TOPIC`, `ROBOT_VIDEO_WRIST_TOPIC`, `ROBOT_VIDEO_TYPE` | (비움), (비움), `/wrist/color/image_raw`, `mjpeg` | |
| `SWAGGER_ENABLED`, `SWAGGER_PATH_PREFIX` | `false`, (비움) | |
| `MANAGEMENT_ENDPOINT_HEALTH_SHOWCOMPONENTS` | `always` | 서버는 `never` (밖에는 `UP`/`DOWN` 만 보인다) |

---

## 1.6 배포할 때 알아 둘 것

**경로와 도메인**

- 인터넷에 여는 포트는 Caddy 의 80·443 뿐이다. 백엔드(8080), DB(5432), 브로커(1883·8083·18083), 봇(8000)은 밖에 열지 않는다.
- dev 와 운영이 한 도메인을 쓴다. dev 는 모든 경로 앞에 `/dev` 가 붙고 Caddy 가 떼어서 넘긴다. 그래서 dev 는 쿠키 경로(`/dev`)와 세션 쿠키 이름을 운영과 다르게 둔다.
- 관제 화면은 백엔드와 **같은 도메인, 같은 경로 아래**에 올려야 한다. 로그인이 세션 쿠키이고, 화면이 "화면 주소 + `/api`" 로 부르기 때문이다.
- 도메인을 바꾸면 고칠 곳: `infra/caddy/Caddyfile` 첫 줄, 서버 `.env` 의 `GITLAB_OAUTH_REDIRECT_URI`·`BOT_PUBLIC_URL`, GitLab OAuth 앱의 Redirect URI, 로봇 `robot/src/mm_connectivity/config/mqtt_bridge.yaml` 의 `broker_host`, 게이트웨이의 `GATEWAY_MQTT_URL`·`GATEWAY_API_URL`, Mattermost 슬래시 명령과 GitLab 웹훅 주소.
- Caddyfile 을 고친 뒤 적용: `docker compose exec caddy caddy reload --config /etc/caddy/Caddyfile` (dev 배포 때는 자동으로 한다).

**배포 흐름**

- `develop` 에 병합해도 dev 서버에 올라가지 않는다. `a201-dev-deploy` 를 눌러야 한다. 배포하면 Mattermost 에 알림이 온다.
- 배포는 백엔드를 다시 시작한다. 로그인 세션이 서버 메모리에 있어서 **배포 뒤에는 다시 로그인해야 한다.** 로봇 작업·측정 중에는 배포하지 않는다.
- 롤백: 헬스체크가 실패하면 `deploy.sh` 가 이전 커밋 태그로 되돌린다. 손으로 되돌릴 때는 이전 커밋 해시로 `deploy.sh dev <해시>` 를 다시 돌린다.
- 화면 빌드가 실패해도 백엔드 배포는 유지되고 이전 화면이 남는다.
- `gradlew` 가 실행 권한 없이 커밋돼 있다. 리눅스에서 직접 빌드할 때는 `chmod +x gradlew` 를 먼저 한다 (Dockerfile 과 Jenkinsfile 은 이미 한다).
- 백엔드 테스트는 Testcontainers 를 써서 Jenkins 컨테이너가 아니라 호스트 Docker 에서 돈다 (`deploy.sh test <해시>`).

**DB**

- 스키마는 Flyway 마이그레이션(`V1` ~ `V13`)으로만 바꾼다. JPA 는 `ddl-auto: validate` 라 테이블을 만들지 않는다.
- 이미 적용된 마이그레이션 파일은 고치지 않는다. 고치면 체크섬이 달라 백엔드가 뜨지 않는다.
- 백업: `deploy.sh backup` 이 `pg_dump -Fc` 로 `~/a201-backup/<환경>-<시각>.dump` 를 만든다. 서버 안에만 7일 둔다.
- `.env` 의 `DB_PASSWORD` 는 DB 볼륨이 처음 만들어질 때만 쓰인다. 나중에 바꾸면 백엔드가 붙지 못한다 (봇 DB 도 같다).

**MQTT 브로커**

- EMQX 는 5.8.9 로 고정한다. 5.9 부터 라이선스가 BSL 이다.
- 환경마다 브로커를 따로 띄운다. 로봇은 주소로 환경을 고른다: dev `wss://k15a201.p.ssafy.io/dev/mqtt`, 운영 `wss://k15a201.p.ssafy.io/mqtt`.
- 계정은 `.env` 가 기준이다. 브로커는 시작할 때마다 내장 DB 를 비우고 `.env` 로 계정을 다시 만든다 (`infra/app/emqx/start.sh`). 로봇을 더하거나 비밀번호를 바꾸면 `.env` 를 고치고 다시 배포한다.
- 토픽 권한은 `infra/app/emqx/acl.conf` 에 있고 표에 없는 것은 모두 거부한다. 로봇 계정 이름은 `mm-숫자`, 설비 계정 이름은 `eq-` 로 시작해야 한다.
- 같은 클라이언트 ID 가 둘 붙으면 서로 끊는다. 시뮬레이터와 실물 로봇을 같은 브로커에 `mm-01` 로 같이 붙이지 않는다.

**시연 설정**

- 시연과 10회 측정은 `OPERATOR_APPROVAL_REQUIRED=false` 로 한다. 시연용 관제 화면에는 승인 버튼이 없어서, `true` 면 작업이 승인 대기에서 멈춘다. 바꾼 뒤 다시 배포해야 반영되고, 새로 만드는 작업부터 적용된다.
- 로봇 카메라 영상은 서버가 로봇의 web_video_server(8080)에 직접 붙어 넘긴다. EC2 는 교육장 로봇 망에 닿지 못하므로 `ROBOT_VIDEO_URL` 에 서버가 닿는 주소(Tailscale 등)를 넣어야 영상이 나온다.

---

## 1.7 DB 접속 정보와 설정 파일 목록

### DB

| 항목 | 값 |
| --- | --- |
| DBMS | PostgreSQL 17 |
| 주소 | 로컬 `localhost:5432` · 서버는 컨테이너 `postgres:5432` (밖에 열지 않음, 컨테이너 이름 `a201-dev-postgres-1`) |
| DB 이름 / 사용자 | `a201` / `a201` |
| 비밀번호 | 로컬 `a201` (`backend/compose.yaml` 기본값) · 서버는 `infra/app/.env.dev` 의 `DB_PASSWORD` |
| JDBC URL | `jdbc:postgresql://${DB_HOST}:${DB_PORT}/${DB_NAME}` |
| 테이블 | 15개 + `flyway_schema_history` ([3장](03_db_dump/README.md)) |
| 서버에서 접속 | `docker exec -it a201-dev-postgres-1 psql -U a201 -d a201` |

봇은 DB를 따로 쓴다: `pgvector/pgvector:pg17`, DB `bot`, 사용자 `bot`(`BOT_DB_USERNAME`), 비밀번호 `BOT_DB_PASSWORD`, 컨테이너 `a201-dev-bot-db-1`.

### 계정

| 계정 | 어디에 정의되나 |
| --- | --- |
| DB 사용자 `a201` | 서버 `.env` 의 `DB_USERNAME`·`DB_PASSWORD` |
| 운영자·관리자 (`app_user` 테이블) | GitLab username 으로 등록. 비밀번호 없음. 첫 관리자는 `INITIAL_ADMIN_GITLAB_USERNAME` |
| 브로커 계정 `backend`, `mm-01`, `eq-lin-01` | 서버 `.env` 의 `MQTT_*_PASSWORD(S)` → `infra/app/emqx/start.sh` 가 만든다 |
| EMQX 대시보드 `admin` | 서버 `.env` 의 `MQTT_DASHBOARD_PASSWORD` |
| 설비 장치 키 | 서버 `.env` 의 `EQUIPMENT_DEVICE_KEYS`(해시), 게이트웨이의 `GATEWAY_DEVICE_KEY`(원문) |
| Jenkins | Jenkins 안 계정. Credentials `ec2-deploy`, `mm-webhook`, GitLab 토큰 |

### 설정 파일

| 파일 | 내용 | git |
| --- | --- | --- |
| `backend/src/main/resources/application.yml` | DB 접속(`spring.datasource`), 로봇 ID, 체결 볼트 표, MQTT, 인증, 영상, Swagger. 값은 환경 변수로 덮어쓴다 | O |
| `backend/src/test/resources/config/application.yml` | 테스트용 덮어쓰기 | O |
| `backend/.env.example` | 로컬 백엔드 환경 변수 목록 | O |
| `backend/compose.yaml` | 로컬 DB·브로커 (기본 계정) | O |
| `backend/src/main/resources/db/migration/V1__init.sql` ~ `V13__operator_approval.sql` | 스키마 | O |
| `infra/app/.env.example` | 서버 환경 변수 목록 | O |
| `infra/app/.env.dev`, `infra/app/.env.prod` | **서버에만 있는 실제 값** (권한 600) | X |
| `infra/app/compose.yml` | 환경별 컨테이너 구성, `.env` → 백엔드 변수 연결 | O |
| `infra/app/emqx/start.sh`, `cluster.hocon`, `acl.conf` | 브로커 계정·인증·토픽 권한 | O |
| `infra/docker-compose.yml` | Caddy, Jenkins | O |
| `infra/caddy/Caddyfile` | 도메인과 경로별 프록시 | O |
| `infra/Jenkinsfile`, `Jenkinsfile.dev-deploy`, `Jenkinsfile.backup` | 파이프라인 | O |
| `infra/deploy/deploy.sh` | 배포·테스트·백업 | O |
| `frontend/vite.config.ts` | 개발 서버 프록시 | O |
| `bot/app/config.py`, `bot/alembic.ini`, `bot/owners.yaml` | 봇 설정, 봇 DB 마이그레이션, 담당자 표 | O |
| `equipment/gateway/.env.example` | 게이트웨이 환경 변수 목록 | O |
| `robot/src/mm_connectivity/config/mqtt_bridge.yaml` | 로봇의 브로커 주소·로봇 ID | O |
| 로봇 Pi `~/.config/mm/robot.env` | 로봇의 `MQTT_PASSWORD` (권한 600) | X |
| `Docs/spec/erd.md` | ERD 와 테이블 설명 | O |

---

## 1.8 서버 밖 장치 (관제 PC·로봇·펌웨어·AI)

각 파트 문서를 요약했다. 자세한 절차와 주의 사항은 표의 문서가 기준이다.

### 설비 게이트웨이 (관제 PC) — `equipment/gateway/README.md`

필요한 것: Python 3.10 이상, uv.

```bash
cd equipment/gateway
```

```bash
uv sync
```

```bash
uv run python -m gateway make-baseline --out var/baseline.json
```

```bash
uv run python -m gateway run --baseline var/baseline.json --mqtt-url wss://k15a201.p.ssafy.io/dev/mqtt --api-url https://k15a201.p.ssafy.io/dev
```

| 환경 변수 | 설명 |
| --- | --- |
| `GATEWAY_EQUIPMENT_ID` | 설비 ID (기본 `eq-lin-01`) |
| `GATEWAY_MQTT_URL`, `GATEWAY_API_URL` | 브로커·백엔드 주소 |
| `GATEWAY_MQTT_PASSWORD` | 서버 `MQTT_EQUIPMENT_PASSWORDS` 에 넣은 이 설비의 비밀번호 |
| `GATEWAY_DEVICE_KEY` | 장치 키 원문 (서버에는 해시) |
| `GATEWAY_BASELINE`, `GATEWAY_DATA_DIR` | 기준선 파일, 데이터 폴더 |

- 서버에 설비(`eq-lin-01`)가 등록돼 있어야 한다. 없으면 진동 요약·이상 이벤트가 404 로 버려진다.
- develop `93c5259` 의 README 기준으로 게이트웨이는 가짜 설비(`--equipment mock`)로 돈다. `--mock-loose-after <초>` 로 풀림을 주입한다.

### 로봇 (Raspberry Pi 5) — `robot/rpi/README.md`

| 항목 | 값 |
| --- | --- |
| OS | Ubuntu 24.04 (aarch64) |
| ROS | ROS 2 Jazzy (ros-base), MoveIt, ros2_control, Nav2 일부, rosbridge |
| 그 밖 | Miniforge(conda `lerobot` 환경, LeRobot 0.6.2, torch 2.11.0 CPU), `python3-paho-mqtt` |

1. Pi 에 ROS 2 Jazzy 와 패키지를 설치한다 (`robot/rpi/README.md` 'ROS 2 Jazzy 와 실물 팔 드라이버', 'Nav2').
2. 개발 PC 에서 배포한다. 커밋된 `robot/` 만 Pi 로 보내 빌드하고 `~/mm/current` 를 바꾼다.

```bash
robot/rpi/deploy.sh mm-01 origin/develop
```

3. Pi 에 udev 규칙(`robot/rpi/udev/70-robot-devices.rules`)과 사용자 서비스(`robot/rpi/systemd/mm-robot.service`)를 설치하고, `~/.config/mm/robot.env` 에 `MQTT_PASSWORD=<mm-01 비밀번호>` 를 넣는다 (`robot/rpi/README.md` '자동 시작과 통합 확인').
4. Pi 가 켜지면 `mm-robot` 서비스가 `mm_bringup robot.launch.py` 를 띄운다. 상태는 `systemctl --user status mm-robot`.

- Windows 에서 배포할 때 `deploy.sh` 가 `core.autocrlf` 를 끄고 보낸다. 손으로 `git archive` 를 쓰면 줄바꿈이 CRLF 로 바뀌어 노드가 죽는다.
- 전원은 배터리(XT30)를 먼저, Pi 를 나중에 켠다.
- 서비스 재시작, 팔·차체를 움직이는 일은 사람이 한다.

### 펌웨어 (NUCLEO-F103RB) — `firmware/base_fw/README.md`, `firmware/equip_fw/README.md`

| 보드 | 펌웨어 | 연결 |
| --- | --- | --- |
| NUCLEO #2 (차체) | `firmware/base_fw` | Pi `/dev/base_mcu` |
| NUCLEO #1 (모형 설비) | `firmware/equip_fw` | 관제 PC USB 가상 COM |

- STM32CubeIDE 로 빌드하고 올린다. 메시지 헤더는 `interfaces/mcu/messages.yaml` 에서 `interfaces/mcu/generate.py` 로 만든다.
- PC 호스트 테스트는 `make check` 의 `scripts/check.d/firmware.sh` 가 돌린다.
- 플래싱과 실물 시험은 사람이 한다.

### 시뮬레이션 — `robot/src/robot_isaac/README.md`

GCP VM `g2-standard-8`(NVIDIA L4), Ubuntu 24.04, Isaac Sim 6.2, ROS 2 Jazzy + MoveIt. 서버 배포와는 따로 돈다.

### AI 학습 — `ai/README.md`, `ai/docs/compute-env.md`

SSAFY GPU 서버(H200, JupyterLab)에서 LeRobot 0.6.2, torch 2.11.0 으로 ACT 정책을 학습한다. 서버 배포와는 따로 돈다.
