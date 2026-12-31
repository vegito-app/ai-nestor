#!/bin/bash
set +x
set -eu
test "$(id -u)" = 0
swap=$(swapon --show=NAME --noheadings)
test -z "$swap"
PROFILE=${1:?expected ai-nestor or metrics-collector}
ROLE=$PROFILE
(
  set +x
  set -eu
  umask 077
  case "$PROFILE" in ai-nestor|metrics-collector) ;; *) exit 1 ;; esac
  case "$ROLE" in ''|*[!a-zA-Z0-9_-]*) exit 1 ;; esac
  input="/run/github-input-$PROFILE"
  output="/run/github-output-$PROFILE"
  account="github-$PROFILE"
  test "$(stat -f -c %T /run)" = tmpfs
  install -d -m 0700 -o "$account" -g "$(id -gn "$account")" "$input" "$output"
  tmp=$(mktemp -d "/run/.rotate.XXXXXXXX")
  trap 'rm -f "$tmp/role_id" "$tmp/secret_id"; rmdir "$tmp"' EXIT
  vault read -field=role_id "auth/approle/role/$ROLE/role-id" > "$tmp/role_id"
  vault write -field=secret_id -f "auth/approle/role/$ROLE/secret-id" > "$tmp/secret_id"
  for name in role_id secret_id; do
    test -s "$tmp/$name"
    chown "$account:" "$tmp/$name"
    mv -f "$tmp/$name" "$input/$name"
  done
)
