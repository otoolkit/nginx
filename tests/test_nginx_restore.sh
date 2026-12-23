#!/usr/bin/env bash
# nginx 备份/恢复/审计测试（离线 fixture）。
set -u
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/test_helper.sh"

ENTRY="$TEST_ROOT/bin/nginxtoolbox"
WORK=$(tmpdir)
export HOME="$WORK/home"
mkdir -p "$HOME" "$WORK/conf/conf.d"
export NGTB_LOG_DIR="$WORK/logs"
export NGTB_BACKUP_DIR="$WORK/backups"

cat >"$WORK/conf/nginx.conf" <<'EOF'
worker_processes auto;
events { worker_connections 1024; }
http {
  server_tokens on;
  autoindex on;
  ssl_protocols TLSv1 TLSv1.2;
  include conf.d/*.conf;
}
EOF
cat >"$WORK/conf/conf.d/site.conf" <<'EOF'
server {
  listen 80;
  server_name example.com;
  root /var/www/html;
}
EOF

assert_exit_code 0 "$ENTRY" instance add demo --conf "$WORK/conf/nginx.conf"
assert_exit_code 0 "$ENTRY" instance use demo

bk=$("$ENTRY" backup create 2>/dev/null | awk 'NF { last=$0 } END { print last }')
assert_true test -d "$bk"
assert_true test -f "$bk/manifest.json"
assert_true test -f "$bk/config.tar.gz"
assert_exit_code 0 "$ENTRY" backup verify "$bk"
out=$("$ENTRY" backup list 2>/dev/null)
assert_contains "$out" "demo-" "backup list shows backup"

printf '# changed\n' >>"$WORK/conf/nginx.conf"
out=$("$ENTRY" restore "$bk" 2>/dev/null)
assert_contains "$out" "mode: dry-run" "restore dry-run"
assert_contains "$(cat "$WORK/conf/nginx.conf")" "# changed" "dry-run does not write"
assert_exit_code 3 "$ENTRY" restore "$bk" --apply
assert_exit_code 0 "$ENTRY" restore "$bk" --apply --yes
assert_not_contains "$(cat "$WORK/conf/nginx.conf")" "# changed" "restore applied"

# tampered archive must fail verification (exit 5)
bk2=$("$ENTRY" backup create 2>/dev/null | awk 'NF { last=$0 } END { print last }')
printf 'x' >>"$bk2/config.tar.gz"
assert_exit_code 5 "$ENTRY" backup verify "$bk2"

# production guard
assert_exit_code 0 "$ENTRY" instance add prod --conf "$WORK/conf/nginx.conf" --env production
pbk=$("$ENTRY" backup create -i prod 2>/dev/null | awk 'NF { last=$0 } END { print last }')
assert_exit_code 3 "$ENTRY" restore "$pbk" -i prod --apply --yes
assert_exit_code 0 "$ENTRY" restore "$pbk" -i prod --apply --yes --confirm-production prod

out=$("$ENTRY" audit --json 2>/dev/null)
assert_contains "$out" '"id":"server_tokens"' "audit server_tokens"
assert_contains "$out" '"id":"autoindex"' "audit autoindex"
assert_contains "$out" '"id":"ssl_protocols"' "audit ssl_protocols"
assert_contains "$out" '"fail":1' "audit fail count"
