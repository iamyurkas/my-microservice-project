#!/bin/sh
set -eu
set +x

: "${GITOPS_KEY:?Missing GitOps SSH credential}"
: "${IMAGE_TAG:?Missing image tag}"

export GIT_SSH_COMMAND="ssh -i ${GITOPS_KEY} -o IdentitiesOnly=yes -o BatchMode=yes -o StrictHostKeyChecking=yes -o UserKnownHostsFile=${WORKSPACE}/lesson-8-9/ci/github_known_hosts"

git clone --depth 1 --branch main \
  git@github.com:iamyurkas/lesson-8-9-gitops.git \
  gitops-checkout

VALUES="gitops-checkout/charts/django-app/values.yaml"

grep -q '^  tag:' "$VALUES"
sed -i "s/^  tag:.*/  tag: \"${IMAGE_TAG}\"/" "$VALUES"

git -C gitops-checkout add charts/django-app/values.yaml

if git -C gitops-checkout diff --cached --quiet; then
  echo "GitOps already uses image ${IMAGE_TAG}"
else
  git -C gitops-checkout config user.name "Jenkins CI"
  git -C gitops-checkout config user.email "jenkins-ci@users.noreply.github.com"

  git -C gitops-checkout commit \
    -m "Deploy Django image ${IMAGE_TAG}"

  git -C gitops-checkout push origin HEAD:main

  echo "GitOps updated to ${IMAGE_TAG}"
fi
