#!/usr/bin/env bash
# GitHub Actions release.yml 과 같은 순서를 로컬에서 흉내 낸다: 태그 checkout -> pytest -> 통과 시에만 docker build
set -uo pipefail
cd "$(dirname "$0")/.."; source deploy/config.sh
tag="${1:?태그}"; wt=$(mktemp -d)
git worktree add -q --detach "$wt" "$tag"
echo "== [test] $tag"
if (cd "$wt" && "$OLDPWD/.venv/bin/pytest" -q); then
    echo "== [release] 테스트 통과 -> $IMAGE:$tag 빌드"
    docker build -q -t "$IMAGE:$tag" "$wt" && rc=0 || rc=1
else
    echo "== [release] 건너뜀: 테스트 실패로 이미지를 만들지 않음"; rc=1
fi
git worktree remove --force "$wt"; exit $rc
