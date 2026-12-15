# 문서 목록

프로젝트에서 **확정된 기준 문서**를 모아 둔다. 초안과 토론은 Jira·Notion·Claude 문서에서 하고, 합의가 끝난 내용만 MR로 이 폴더에 반영한다.

| 문서                                       | 내용                                                        | 원본 이슈                                                         |
| ------------------------------------------ | ----------------------------------------------------------- | ----------------------------------------------------------------- |
| [PROJECT_PLAN.md](./PROJECT_PLAN.md)       | 기획서: 기획 의도, 해결 방안, 대표 시나리오, 결정 사항, 일정 | [S15P31A201-22](https://ssafy.atlassian.net/browse/S15P31A201-22) |
| [REQUIREMENTS.md](./REQUIREMENTS.md)       | 사용자 요구사항 정의서: UR·FR·NFR·제약, 결정 번호, 미결 사항 | [S15P31A201-33](https://ssafy.atlassian.net/browse/S15P31A201-33) |
| [GIT_CONVENTION.md](./GIT_CONVENTION.md)   | 브랜치·커밋·MR 규칙과 자동 검사                             | [S15P31A201-19](https://ssafy.atlassian.net/browse/S15P31A201-19) |
| [SIMULATOR.md](./SIMULATOR.md)             | 시뮬레이터 결정(D12): Gazebo 선택 근거, 측정 결과, 운영 기준 | [S15P31A201-106](https://ssafy.atlassian.net/browse/S15P31A201-106) |
| [END_EFFECTOR_PLAN.md](./END_EFFECTOR_PLAN.md) | 엔드이펙터 후보 비교, 툴체인저(돌려 잠금) 결정·CAD v1·구매·확인 항목 | [S15P31A201-16](https://ssafy.atlassian.net/browse/S15P31A201-16) |
| [HANDOFF_SIM.md](./HANDOFF_SIM.md) | 시뮬레이션 담당 인수인계(11/05): 열린 업무, GCP Isaac VM 현황·마이그레이션, 미결 사항 | [S15P31A201-173](https://ssafy.atlassian.net/browse/S15P31A201-173) |

## 문서 관리 규칙

- **기준은 이 폴더다.** Jira 이슈 설명과 내용이 다르면 이 폴더의 문서를 따르고, 다른 쪽을 고친다.
- **변경은 MR로 한다.** 결정이 바뀌면 해당 문서와 기획서의 '변경 이력'을 함께 고치고, 커밋 type은 `📝 docs`를 쓴다.
- **번호는 재사용하지 않는다.** UR·FR·NFR·C·D 번호는 삭제해도 다시 쓰지 않는다.
- **이미지는 `Docs/assets/`에 둔다.** 구성도·흐름도처럼 문서에 들어가는 그림은 파일로 올리고 상대 경로로 링크한다.

## 추가 예정

| 문서                     | 내용                                         | 관련 이슈                                                         |
| ------------------------ | -------------------------------------------- | ----------------------------------------------------------------- |
| `ARCHITECTURE.md`        | 하드웨어·인프라·백엔드·AI·시뮬레이션 구성도 | [S15P31A201-26](https://ssafy.atlassian.net/browse/S15P31A201-26) |
| `JIRA_CONVENTION.md`     | 에픽·이슈 작성 규칙                          | [S15P31A201-35](https://ssafy.atlassian.net/browse/S15P31A201-35) |
| `meetings/YYYY-MM-DD.md` | 회의록                                       | [S15P31A201-38](https://ssafy.atlassian.net/browse/S15P31A201-38) |
