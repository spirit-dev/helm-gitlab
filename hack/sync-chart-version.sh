#!/usr/bin/env bash
# Sync wrapper chart version/appVersion with the gitlab dependency version.
# Run by renovate postUpgradeTasks after a dependency update.
set -euo pipefail
cd "$(dirname "$0")/.."

chart=helm/Chart.yaml
dep=$(awk '/name: gitlab/{f=1} f && /^    version:/{print $2; exit}' "$chart")

# top-level chart version tracks the dependency version
sed -i "s/^version: .*/version: ${dep}/" "$chart"

# appVersion tracks the upstream chart's appVersion (skip silently if fetch fails)
app=$(helm repo add gitlab https://charts.gitlab.io/ --force-update >/dev/null 2>&1 \
  && helm show chart gitlab/gitlab --version "${dep}" | awk '/^appVersion:/{print $2; exit}') || true
if [ -n "${app:-}" ]; then
  sed -i "s/^appVersion: .*/appVersion: \"${app#v}\"/" "$chart"
  # gitlab chart reads global.gitlabVersion from values files for image tags / chart-info
  for f in helm/values.yaml helm/values.turingpi.yaml; do
    [ -f "$f" ] && sed -i "s/^\(\s*gitlabVersion: \).*/\1\"${app#v}\"/" "$f"
  done
fi
