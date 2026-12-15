# 3. DB 덤프

| 파일 | 내용 |
| --- | --- |
| `a201_dump.sql` | 백엔드 DB(`a201`) 덤프. PostgreSQL 17.11, `pg_dump` 일반 SQL 형식 |

## 이 덤프에 든 것

- `develop` 커밋 `93c5259`(2026-11-18)의 스키마다. 마이그레이션 `V1` ~ `V13` 이 모두 적용된 상태다.
- 테이블 15개와 Flyway 이력(`flyway_schema_history`, 13행)이 들어 있다.
- **업무 데이터(설비, 계정, 작업, 진동 기록)는 들어 있지 않다.** 마이그레이션에 초기 데이터가 없고, 이 덤프는 dev 서버가 아니라 빈 PostgreSQL 에 백엔드를 띄워 만든 것이다. dev 서버의 실제 데이터가 든 덤프는 아래 "dev 서버에서 덤프 뜨기"로 만든다.

| 테이블 | 내용 |
| --- | --- |
| `task` | 작업 1건. 판정, 결과 확인, 점검 요청 처리, 승인 |
| `task_order` | 로봇에 보낸 지시 (점검·정비·복귀) |
| `task_step` | 작업의 단계 |
| `task_step_attempt` | 로봇이 단계를 실행한 시도와 결과 |
| `task_bolt` | 작업에서 확인·체결한 볼트 |
| `task_status_change` | 작업 상태가 바뀐 기록 (타임라인) |
| `task_intervention` | 서버가 모르는 사람 개입 기록 |
| `operator_action` | 중단·재개·종료 요청과 로봇 응답 |
| `received_robot_event` | 받은 로봇 이벤트 (중복 거르기) |
| `robot_event` | 로봇 연결·끊김·정지·고장 기록 |
| `app_user` | 운영자·관리자 계정 |
| `equipment` | 설비 |
| `equipment_target` | 설비의 작업 부위 |
| `vibration_sample` | 설비·센서별 진동 요약값 |
| `anomaly_event` | 이상 이벤트 |

칼럼 설명은 `Docs/spec/erd.md` 에 있다.

## 만든 방법

2026-11-18, `develop` `93c5259` 로 아래를 했다.

1. 빈 `postgres:17-alpine` 과 `emqx/emqx:5.8.9` 컨테이너를 띄웠다.
2. `docker build backend` 로 만든 백엔드 이미지를 이 DB에 붙여 띄웠다. Flyway 가 `V1` ~ `V13` 을 적용했고 `/health` 가 `UP` 이었다.
3. 덤프를 떴다.

```bash
docker exec <postgres 컨테이너> pg_dump -U a201 -d a201 --no-owner --no-privileges --restrict-key=a201exec > a201_dump.sql
```

4. 새 DB에 복원한 뒤 백엔드를 붙여 띄웠다. `Successfully validated 13 migrations`, `No migration necessary` 가 나오고 `/health` 가 `UP` 이었다.

## 복원

덤프를 넣을 빈 DB를 만든 뒤 복원한다. `psql` 은 PostgreSQL 17 컨테이너 안의 것을 쓴다 (17.11 로 확인했다. 덤프의 `\restrict` 줄을 오래된 `psql` 은 읽지 못한다). 아래는 로컬 `backend/compose.yaml` 의 PostgreSQL 컨테이너 기준이다.

```bash
docker exec backend-postgres-1 psql -U a201 -d postgres -c "create database a201_restore owner a201"
```

```bash
docker exec -i backend-postgres-1 psql -U a201 -d a201_restore -v ON_ERROR_STOP=1 < exec/03_db_dump/a201_dump.sql
```

- 백엔드는 `DB_NAME=a201_restore` 로 띄우면 이 DB에 붙는다.
- 덤프를 쓰지 않고 빈 DB에 백엔드를 띄워도 같은 스키마가 만들어진다 (Flyway 가 시작할 때 적용).
- 복원한 뒤 첫 관리자와 설비를 넣는다 ([1.4 처음 배포한 뒤 넣을 데이터](../01_build_deploy.md#처음-배포한-뒤-넣을-데이터)).

## dev 서버에서 덤프 뜨기

서버(EC2)에 접속할 수 있는 사람이 한다. 실제 데이터(설비, 계정, 작업 이력)가 든 덤프가 필요하면 이 파일로 `a201_dump.sql` 을 바꾼다.

```bash
docker exec a201-dev-postgres-1 sh -c 'pg_dump -U "$POSTGRES_USER" -d "$POSTGRES_DB" --no-owner --no-privileges' > a201_dump.sql
```

- `app_user` 에는 팀원의 GitLab username 이 들어 있다. 제출 전에 넣어도 되는지 확인한다.
- 서버의 일일 백업은 `~/a201-backup/dev-<시각>.dump` 에 있다 (`pg_dump -Fc` 형식, 7일 보관). 이 형식은 `pg_restore -U a201 -d <DB> --no-owner <파일>` 로 복원한다.

## 봇 DB

수정 요청 봇은 DB를 따로 쓴다 (`a201-dev-bot-db-1`, DB `bot`). 스키마는 봇이 뜰 때 Alembic(`bot/migrations/`)이 만든다. 팀 내부 도구의 데이터라 이 폴더에는 넣지 않았다.
