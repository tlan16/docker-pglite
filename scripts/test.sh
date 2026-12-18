#!/usr/bin/env bash
set -euo pipefail

if (( $# != 0 )); then
  echo "Usage: $0" >&2
  exit 1
fi

root_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
temp_dir="$(mktemp -d "${TMPDIR:-/tmp}/pglite-test.XXXXXXXX")"
project_name="$(basename "$temp_dir" | tr '[:upper:]' '[:lower:]' | tr '.' '-')"
compose=(docker compose --project-name "$project_name" --file "$root_dir/docker-compose.yaml" --profile test)

cleanup() {
  local status=$?
  trap - EXIT
  if ! "${compose[@]}" down --volumes --rmi local --remove-orphans; then
    echo "Failed to clean up test containers, volumes, or image" >&2
    status=1
  fi
  if ! rmdir "$temp_dir"; then
    echo "Failed to remove temporary directory: $temp_dir" >&2
    status=1
  fi
  exit "$status"
}
trap cleanup EXIT

wait_for_database() {
  local attempt
  for ((attempt = 1; attempt <= 60; attempt++)); do
    if "${compose[@]}" exec --no-TTY client pg_isready --quiet; then
      return 0
    fi
    sleep 1
  done
  echo "Database did not become ready" >&2
  "${compose[@]}" logs test-app
  return 1
}

echo "Building and starting test containers"
"${compose[@]}" up --detach --build test-app client
wait_for_database

echo "Running SQL tests"
"${compose[@]}" exec --no-TTY client psql --no-password --set ON_ERROR_STOP=1 --file /tests/test1.sql
"${compose[@]}" exec --no-TTY client psql --no-password --set ON_ERROR_STOP=1 --file /tests/test2.sql

echo "Restarting container to test persistence"
"${compose[@]}" restart test-app
wait_for_database
"${compose[@]}" exec --no-TTY client psql --no-password --set ON_ERROR_STOP=1 --file /tests/test2.sql

echo "All tests passed"
