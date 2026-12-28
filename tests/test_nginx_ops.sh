#!/usr/bin/env bash
# nginx 领域命令测试：使用 fixture 配置与 mock nginx/openssl/curl，离线运行。
set -u
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/test_helper.sh"

ENTRY="$TEST_ROOT/bin/nginxtoolbox"
WORK=$(tmpdir)
export HOME="$WORK/home"
mkdir -p "$HOME" "$WORK/bin" "$WORK/conf.d"
export NGTB_LOG_DIR="$WORK/logs"
export PATH="$WORK/bin:$PATH"

cat >"$WORK/nginx.conf" <<EOF
worker_processes auto;
events { worker_connections 1024; }
http {
  include $WORK/conf.d/*.conf;
}
EOF
cat >"$WORK/conf.d/site.conf" <<EOF
upstream app_backend {
  server 10.0.0.1:8080;
  server 10.0.0.2:8080;
}
server {
  listen 80;
  server_name example.com;
  root /var/www/html;
  ssl_certificate $WORK/cert.pem;
  location / { proxy_pass http://app_backend; }
}
EOF
printf 'CERT\n' >"$WORK/cert.pem"
cat >"$WORK/error.log" <<'EOF'
2026/12/22 10:00:00 [error] 123#0: *1 connect() failed
2026/12/22 10:00:01 [warn] 123#0: *2 upstream slowed
2026/12/22 10:00:02 [error] 123#0: *3 timeout
EOF

cat >"$WORK/bin/nginx" <<'SH'
#!/usr/bin/env bash
case " $* " in
  *" -v "*) printf 'nginx version: nginx/1.30.9\n' >&2; exit 0 ;;
  *" -t "*) exit 0 ;;
esac
exit 0
SH
cat >"$WORK/bin/openssl" <<'SH'
#!/usr/bin/env bash
case " $* " in
  *" -checkend "*) exit 0 ;;
  *" -subject "*" -issuer "*" -enddate "*) printf 'subject=CN = example.com\nissuer=CN = Test CA\nnotAfter=Dec 31 23:59:59 2030 GMT\n'; exit 0 ;;
  *" -subject "*) printf 'subject=CN = example.com\n'; exit 0 ;;
  *" -issuer "*) printf 'issuer=CN = Test CA\n'; exit 0 ;;
  *" -enddate "*) printf 'notAfter=Dec 31 23:59:59 2030 GMT\n'; exit 0 ;;
esac
exit 0
SH
cat >"$WORK/bin/curl" <<'SH'
#!/usr/bin/env bash
printf 'Active connections: 291 \nserver accepts handled requests\n 16630948 16630948 31070465 \nReading: 6 Writing: 179 Waiting: 106 \n'
SH
chmod +x "$WORK/bin/nginx" "$WORK/bin/openssl" "$WORK/bin/curl"

assert_exit_code 0 "$ENTRY" instance add demo --conf "$WORK/nginx.conf" --status-url "http://127.0.0.1/status" --error-log "$WORK/error.log"
assert_exit_code 0 "$ENTRY" instance use demo

out=$("$ENTRY" config --json 2>/dev/null)
assert_contains "$out" '"valid":true' "config valid"
assert_contains "$out" '"servers":1' "config server count"
assert_contains "$out" '"upstreams":1' "config upstream count"

out=$("$ENTRY" vhosts --json 2>/dev/null)
assert_contains "$out" '"server_name":"example.com"' "vhosts server_name"
assert_contains "$out" '"listen":"80"' "vhosts listen"
assert_contains "$out" '"root":"/var/www/html"' "vhosts root"

out=$("$ENTRY" upstreams --json 2>/dev/null)
assert_contains "$out" '"name":"app_backend"' "upstreams name"
assert_contains "$out" '10.0.0.1:8080' "upstreams server"

out=$("$ENTRY" status --json 2>/dev/null)
assert_contains "$out" '"active":291' "status active"
assert_contains "$out" '"requests":31070465' "status requests"
assert_contains "$out" '"waiting":106' "status waiting"

out=$("$ENTRY" certs --json 2>/dev/null)
assert_contains "$out" '"subject":"CN = example.com"' "certs subject"
assert_contains "$out" '"valid":true' "certs valid"

out=$("$ENTRY" logs --json -n 2 2>/dev/null)
assert_contains "$out" '"error":2' "logs error count"
assert_contains "$out" '"warn":1' "logs warn count"
assert_contains "$out" 'timeout' "logs tail"

out=$("$ENTRY" related --json 2>/dev/null)
assert_contains "$out" '"cli":"grafanatoolbox"' "related grafana"
assert_contains "$out" '"cli":"prometheustoolbox"' "related prometheus"

assert_exit_code 0 "$ENTRY" instance add nostatus --conf "$WORK/nginx.conf"
assert_exit_code 3 "$ENTRY" status -i nostatus
assert_exit_code 3 "$ENTRY" logs -i demo /no/such/error.log

# CASE: audit --json 的 instance 字段是当前实例名（曾丢失 printf 参数变空）
out=$("$ENTRY" audit --json 2>/dev/null)
assert_contains "$out" '"instance":"demo"' "audit json instance name"

# CASE: vhosts 有 ssl_certificate 但没有 root 时不串列
cat >"$WORK/ssl-only.conf" <<EOF
server {
  listen 443 ssl;
  server_name tls.example.com;
  ssl_certificate $WORK/cert.pem;
}
EOF
assert_exit_code 0 "$ENTRY" instance add sslonly --conf "$WORK/ssl-only.conf"
out=$("$ENTRY" vhosts -i sslonly --json 2>/dev/null)
assert_contains "$out" '"root":""' "vhosts empty root preserved"
assert_contains "$out" "\"ssl_certificate\":\"$WORK/cert.pem\"" "vhosts cert stays in ssl_certificate"

# CASE: config 使用实例 profile 的 --bin（而非只认 PATH 的 nginx）
mkdir -p "$WORK/bin2"
cat >"$WORK/bin2/nginx" <<'SH'
#!/usr/bin/env bash
case " $* " in
  *" -v "*) printf 'nginx version: nginx/1.30.9\n' >&2; exit 0 ;;
  *" -t "*) exit 1 ;;
esac
exit 0
SH
chmod +x "$WORK/bin2/nginx"
assert_exit_code 0 "$ENTRY" instance add custombin --conf "$WORK/nginx.conf" --bin "$WORK/bin2/nginx"
out=$("$ENTRY" config -i custombin --json 2>/dev/null)
assert_contains "$out" '"valid":false' "config honors per-instance NGTB_BIN"
