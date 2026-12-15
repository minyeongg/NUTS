# 2. 외부 서비스

프로젝트가 쓰는 외부 서비스와, 가입·설정에 필요한 정보를 적는다.
실제 키·토큰·비밀번호는 저장소에 없다. 서버의 `infra/app/.env.dev`(운영은 `.env.prod`)와 Jenkins Credentials 에만 있다.

## 한눈에

| # | 서비스 | 쓰는 곳 | 없으면 |
| --- | --- | --- | --- |
| 1 | SSAFY GitLab OAuth (`lab.ssafy.com`) | 관제 화면 운영자 로그인 (소셜 인증) | 서버에서 로그인할 수 없다 |
| 2 | AWS EC2 (SSAFY 제공) | 서버 전체 | - |
| 3 | 인증서 자동 발급 (Caddy) | HTTPS | https 접속이 안 된다 |
| 4 | SSAFY GitLab 저장소·웹훅·토큰 | 소스, CI, 봇 | 자동 빌드·봇의 MR 연동이 빠진다 |
| 5 | Mattermost (SSAFY) | 빌드·배포 알림, 수정 요청 봇 | 알림과 봇 명령이 빠진다. 서비스는 돈다 |
| 6 | Jira (`ssafy.atlassian.net`) | 수정 요청 봇의 이슈 검색·생성 | 봇이 이슈를 만들지 않는다 |
| 7 | Anthropic Claude API | 수정 요청 봇의 요청 정리 | 봇이 규칙 기반으로 동작한다 |
| 8 | 공개 저장소 (Docker Hub, Maven Central, npm, PyPI, GitHub, Hugging Face) | 빌드·이미지·모델 내려받기 | 빌드할 수 없다 |
| 9 | SSAFY GPU 서버 | AI 학습 | 학습을 다른 GPU 로 해야 한다 |
| 10 | GCP VM | 시뮬레이션 (Isaac Sim) | 시뮬레이션을 다른 장비로 해야 한다 |

- 서비스가 도는 데 꼭 필요한 것은 1~3이다. 5~7은 팀 내부 도구(수정 요청 봇, 알림)용이다.
- 포톤 클라우드, 코드 컴파일 서비스, 결제, 지도, 문자·메일 발송 서비스는 쓰지 않는다.

---

## 2.1 SSAFY GitLab OAuth — 운영자 로그인

관제 화면은 SSAFY GitLab 계정으로 로그인한다 (OAuth 2.0 Authorization Code, `Docs/spec/api.md` 9.1). 아이디·비밀번호 로그인은 없다.

**애플리케이션 만들기**

1. `https://lab.ssafy.com` 로그인 → 사용자 설정(User Settings) → Applications → 새 애플리케이션.
2. 아래 값으로 만든다. 환경(dev, 운영)마다 하나씩 만든다.

| 항목 | 값 |
| --- | --- |
| Redirect URI (dev) | `https://k15a201.p.ssafy.io/dev/api/auth/oauth2/code/gitlab` |
| Redirect URI (운영) | `https://k15a201.p.ssafy.io/api/auth/oauth2/code/gitlab` |
| Confidential | 체크 |
| Scopes | `read_user` 하나만 |

3. 발급된 Application ID 와 Secret 을 서버 `.env` 에 넣고 다시 배포한다.

| 서버 `.env` 키 | 값 |
| --- | --- |
| `GITLAB_OAUTH_CLIENT_ID` | Application ID |
| `GITLAB_OAUTH_CLIENT_SECRET` | Secret |
| `GITLAB_OAUTH_REDIRECT_URI` | 위 Redirect URI 와 같은 값 |
| `INITIAL_ADMIN_GITLAB_USERNAME` | 첫 관리자가 될 GitLab username |

**알아 둘 것**

- lab.ssafy.com 계정이 있다고 로그인되지 않는다. 관리자가 `POST /api/users` 로 등록한 GitLab username 만 로그인한다. 등록되지 않은 계정은 `?error=NOT_REGISTERED` 로 돌아온다.
- 서버는 GitLab 토큰을 로그인할 때 사용자 정보를 읽는 데만 쓰고 저장하지 않는다.
- `GITLAB_OAUTH_CLIENT_ID` 를 비우면 GitLab 로그인이 꺼진다.
- 로컬 개발은 GitLab 앱 없이 개발용 로그인(`AUTH_DEV_LOGIN=true`)을 쓴다. 서버에서는 켜지 않는다.
- GitLab 주소를 바꾸려면 백엔드 환경 변수 `GITLAB_BASE_URL`(기본 `https://lab.ssafy.com`)을 바꾼다.

## 2.2 AWS EC2 (SSAFY 제공)

| 항목 | 값 |
| --- | --- |
| 도메인 | `k15a201.p.ssafy.io` |
| 사양 | 4코어, 메모리 15GB |
| 접속 | SSH (사용자 `ubuntu`, SSAFY 가 준 키 파일). 키 파일은 저장소에 없다 |
| 여는 포트 | 80, 443 (Caddy). SSH 22 |
| 올라가는 것 | Caddy, Jenkins, 환경별 백엔드·PostgreSQL·EMQX·봇 |

- 보안그룹은 팀이 바꿀 수 없다.
- 로봇과 게이트웨이도 443(WSS)으로 붙는다. 교육장에서는 밖으로 나가는 443 연결만 되기 때문이다.
- 다른 서버로 옮길 때 고칠 곳은 [1.6 경로와 도메인](01_build_deploy.md#16-배포할-때-알아-둘-것)에 있다.

## 2.3 HTTPS 인증서 (Caddy 자동 발급)

Caddy 가 `infra/caddy/Caddyfile` 첫 줄의 도메인으로 인증서를 스스로 발급·갱신한다. 가입하거나 넣을 키는 없다.

- 조건: 도메인이 서버를 가리키고, 80·443 이 밖에서 열려 있어야 한다.
- 인증서는 Docker 볼륨 `caddy_data` 에 남는다.

## 2.4 SSAFY GitLab 저장소·웹훅·토큰

| 무엇 | 만드는 곳 | 넣는 곳 |
| --- | --- | --- |
| 저장소 | `https://lab.ssafy.com/s15-final/S15P31A201` | - |
| 읽기 전용 토큰 (서버 clone, Jenkins) | 저장소 → Settings → Access Tokens | 서버 `~/.git-credentials`, Jenkins Credentials (Username with password) |
| Push 웹훅 → Jenkins | 저장소 → Settings → Webhooks, Push events | URL `https://k15a201.p.ssafy.io/jenkins/git/notifyCommit?url=https://lab.ssafy.com/s15-final/S15P31A201.git&token=<토큰>`. 토큰은 Jenkins 관리 → 보안 → Git plugin notifyCommit access tokens |
| 읽기 전용 토큰 (봇의 MR 조회) | Access Tokens, 권한 `read_api` | 서버 `.env` `GITLAB_TOKEN` |
| MR 웹훅 → 봇 | Webhooks, Merge request events | URL dev `https://k15a201.p.ssafy.io/dev/bot/gitlab`, Secret token = 서버 `.env` `GITLAB_WEBHOOK_SECRET` |
| GitLab CI | `.gitlab-ci.yml` | MR 제목·브랜치 이름 검사만 한다. 빌드·배포는 Jenkins 가 한다 |

2.1 의 OAuth 앱과 여기 토큰은 서로 다른 값이다.

## 2.5 Mattermost (SSAFY, `https://meeting.ssafy.com`)

SSAFY Mattermost 는 봇 계정을 만들 수 없어서 Incoming Webhook 과 슬래시 명령만 쓴다.

| 무엇 | 만드는 곳 | 넣는 곳 |
| --- | --- | --- |
| Incoming Webhook (빌드·배포·백업 알림) | 통합 → Incoming Webhook → 추가, 채널 선택 | Jenkins Credentials `mm-webhook` (Secret text) |
| Incoming Webhook (봇 공지) | 같은 방법 | 서버 `.env` `MATTERMOST_WEBHOOK_URL` |
| 슬래시 명령 `/fix` | 통합 → 슬래시 명령어 → 추가. 트리거 `fix`, Method POST, Request URL dev `https://k15a201.p.ssafy.io/dev/bot/commands` (운영 `/bot/commands`) | 발급된 토큰을 서버 `.env` `MATTERMOST_COMMAND_TOKEN`, Mattermost 주소를 `MATTERMOST_URL` |

## 2.6 Jira (`https://ssafy.atlassian.net`)

수정 요청 봇이 비슷한 이슈를 찾고 새 이슈를 만든다 (`Docs/spec/fix-request-bot.md` 5.3).

| 서버 `.env` 키 | 값 |
| --- | --- |
| `JIRA_URL` | `https://ssafy.atlassian.net` |
| `JIRA_EMAIL` | 토큰을 만든 Jira 계정 이메일 |
| `JIRA_API_TOKEN` | Atlassian 계정 설정 → 보안 → API 토큰에서 만든 값 |
| `JIRA_ISSUE_TYPE`, `JIRA_PARENT` | `작업`, 봇 이슈를 넣을 에픽 키 (선택) |
| `BOT_JIRA_POLL_SECONDS` | 이슈 상태를 확인하는 간격(초), 기본 300 |

- 프로젝트 키는 `S15P31A201` 이다 (`bot/app/config.py`).
- `JIRA_EMAIL`·`JIRA_API_TOKEN` 을 비우면 이슈 검색·생성을 하지 않는다.

## 2.7 Anthropic Claude API

수정 요청 봇이 요청을 정리하고 같은 요청인지 판정할 때 쓴다 (`Docs/spec/fix-request-bot.md` 5.4). 로봇·관제 기능에는 쓰지 않는다.

| 서버 `.env` 키 | 값 |
| --- | --- |
| `ANTHROPIC_API_KEY` | Anthropic Console(`https://console.anthropic.com`)에서 만든 API 키 |
| `BOT_LLM_MODEL` | `claude-opus-5-5` |
| `BOT_LLM_EFFORT` | `low` |

- Console 에서 월 사용 한도를 함께 건다.
- 키를 비우면 LLM 없이 규칙 기반으로 동작한다.

## 2.8 공개 저장소 (가입 없이 내려받는 곳)

빌드와 첫 실행 때 서버가 인터넷으로 내려받는다. 계정은 필요 없지만 서버에서 밖으로 나가는 연결이 돼야 한다.

| 곳 | 받는 것 |
| --- | --- |
| Docker Hub | `caddy:2`, `jenkins/jenkins:lts`, `postgres:17-alpine`, `emqx/emqx:5.8.9`, `eclipse-temurin:21-jdk`·`21-jre`, `node:22-alpine`, `python:3.13-slim`, `pgvector/pgvector:pg17`, `redis:7-alpine` |
| Gradle 배포 서버, Maven Central | Gradle 9.8.1, 백엔드 의존성 |
| npm 레지스트리 | 관제 화면 의존성 |
| PyPI | 봇·게이트웨이 의존성 (uv) |
| GitHub | Jenkins 이미지의 ruff, gitleaks, uv (Releases). 로봇 Pi·GPU 서버의 LeRobot (`huggingface/lerobot` 저장소, 커밋 `3991580a`) |
| Hugging Face | 봇 워커의 임베딩 모델 `sentence-transformers/paraphrase-multilingual-MiniLM-L12-v2` (첫 요청 때 수백 MB, 볼륨 `bot-models` 에 남는다) |
| ROS 2 apt 저장소 | 로봇 Pi·시뮬레이터의 ROS 2 Jazzy 패키지 |

## 2.9 SSAFY GPU 서버 (AI 학습)

| 항목 | 값 |
| --- | --- |
| 제공 | SSAFY. 프로젝트 종료 뒤 7일 안에 삭제된다 |
| 접속 | 브라우저 JupyterLab (JupyterHub), 팀 공용 계정 `k15a201`. SSH 없음 |
| GPU | H200 NVL, 팀은 Device 2 만 쓴다 (`CUDA_VISIBLE_DEVICES=2`) |
| 용도 | LeRobot ACT 학습·평가 |

주소와 사용 규칙은 `ai/docs/compute-env.md` 에 있다. 서비스 실행에는 필요 없다.

## 2.10 GCP VM (시뮬레이션)

| 항목 | 값 |
| --- | --- |
| 인스턴스 | `g2-standard-8` (NVIDIA L4 24GB), Ubuntu 24.04 |
| 용도 | Isaac Sim 6.2 + ROS 2 Jazzy + MoveIt 디지털 트윈 |

설정은 `robot/src/robot_isaac/README.md` 에 있다. 서비스 실행에는 필요 없다.

## 2.11 서버가 로봇 영상을 받는 길

관제 화면의 카메라 영상은 서버가 로봇의 web_video_server(8080)에 직접 붙어 넘긴다. EC2 는 교육장 로봇 망에 닿지 못하므로, 서버가 로봇에 닿는 주소를 서버 `.env` `ROBOT_VIDEO_URL` 에 넣어야 한다 (`infra/app/.env.example` 의 예: Tailscale 주소 `http://100.x.y.z:8080`). 비우면 영상 API 가 503 을 낸다. 어떤 수단을 쓰는지는 인프라·로봇 담당이 정한다.
