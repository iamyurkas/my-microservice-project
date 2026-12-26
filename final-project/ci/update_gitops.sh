#!/bin/sh
set -eu
set +x

: "${GITOPS_KEY:?Missing GitOps SSH credential}"
: "${IMAGE_TAG:?Missing image tag}"
: "${ECR_REPOSITORY:?Missing ECR repository}"

export GIT_SSH_COMMAND="ssh -i ${GITOPS_KEY} -o IdentitiesOnly=yes -o BatchMode=yes -o StrictHostKeyChecking=yes -o UserKnownHostsFile=${WORKSPACE}/final-project/ci/github_known_hosts"

GITOPS_DIR="$(mktemp -d)"
trap 'rm -rf "$GITOPS_DIR"' EXIT

git clone --depth 1 --branch final-gitops \
  git@github.com:iamyurkas/my-microservice-project.git \
  "$GITOPS_DIR"

CHART_PATH="final-project/charts/django-app"

rm -rf "${GITOPS_DIR}/${CHART_PATH}"
mkdir -p "${GITOPS_DIR}/${CHART_PATH}"

cp -a "${WORKSPACE}/${CHART_PATH}/." \
  "${GITOPS_DIR}/${CHART_PATH}/"

VALUES="${GITOPS_DIR}/${CHART_PATH}/values.yaml"

grep -q '^  repository:' "$VALUES"
grep -q '^  tag:' "$VALUES"

sed -i "s|^  repository:.*|  repository: \"${ECR_REPOSITORY}\"|" "$VALUES"
sed -i "s|^  tag:.*|  tag: \"${IMAGE_TAG}\"|" "$VALUES"

git -C "$GITOPS_DIR" add "$CHART_PATH"

if git -C "$GITOPS_DIR" diff --cached --quiet; then
  echo "GitOps already uses image ${IMAGE_TAG}"
else
  git -C "$GITOPS_DIR" config user.name "Jenkins CI"
  git -C "$GITOPS_DIR" config user.email "jenkins-ci@users.noreply.github.com"

  git -C "$GITOPS_DIR" commit \
    -m "Deploy Django image ${IMAGE_TAG}"

  git -C "$GITOPS_DIR" push origin HEAD:final-gitops

  echo "GitOps updated to ${IMAGE_TAG}"
fi
