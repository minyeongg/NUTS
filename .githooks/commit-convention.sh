# 공유 커밋/브랜치 컨벤션 정의 — commit-msg hook과 GitLab CI(.gitlab-ci.yml)가
# 이 파일 하나를 함께 참조한다. 규칙을 바꿀 때는 여기만 수정하면 로컬/서버가 항상 일치한다.
# 상세 설명: Docs/GIT_CONVENTION.md

# grep 정규식 해석이 로케일마다 달라지는 문제를 차단한다.
# LC_ALL=C의 바이트 단위 매칭은 모든 머신과 CI(alpine grep)에서 동일하게 동작한다.
# (규칙이 전부 ASCII라 로케일에 의존할 필요가 없다)
export LC_ALL=C

JIRA_KEY_PATTERN='S15P31A201-[0-9]+'

# 타입 / 범위(파트명). 바꾸면 prepare-commit-msg의 대화형 메뉴도 같이 고친다.
TYPES='feat|fix|hotfix|refactor|docs|chore'
SCOPES='base|arm|nav|sensor|ai|api|web|sim|repo'

# 제목: [지라키] 타입(범위): 무엇을 했는지
SUBJECT_PATTERN='^\['"$JIRA_KEY_PATTERN"'\] ('"$TYPES"')\(('"$SCOPES"')\): .+$'

STATIC_BRANCHES="develop release"
# 브랜치: 타입/지라키-영문-요약
BRANCH_PATTERN='^('"$TYPES"')/'"$JIRA_KEY_PATTERN"'-[a-zA-Z0-9]+(-[a-zA-Z0-9]+)*$'
