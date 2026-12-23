#!/usr/bin/env bash
#
# cheat 子命令：离线命令速查。动作：list（默认）| show TOPIC

cmd_cheat() {
  local __action=""
  cli_opt_init
  cli_opts "$@" || return $?
  __action=${SK_OPTS_LEFT[0]:-list}
  case "$__action" in
    list) cheat_list ;;
    show)
      if [ -z "${SK_OPTS_LEFT[1]:-}" ]; then
        log_error "用法: nginxtoolbox cheat show <topic>"
        return "$SK_USAGE"
      fi
      cheat_show "${SK_OPTS_LEFT[1]}"
      ;;
    *)
      nginx_suggest_action "$__action" list show
      return "$SK_USAGE"
      ;;
  esac
  return $?
}

cheat_list() {
  cat <<'EOF'
config     配置检查与重载
sites      站点与上游
logs       日志摘要
tls        证书检查
openresty  OpenResty 检查
runtime    运行时指标与日志排查
related    OToolkit 生态联动
EOF
  return 0
}

cheat_show() {
  local __topic=${1:-}
  case "$__topic" in
    config)
      cat <<'EOF'
nginx -t
nginx -T
nginx -s reload
systemctl reload nginx
EOF
      ;;
    sites)
      cat <<'EOF'
nginx -T | grep -E 'server_name|listen'
nginx -T | grep -A5 'upstream '
EOF
      ;;
    logs)
      cat <<'EOF'
tail -n 200 /var/log/nginx/access.log
tail -n 200 /var/log/nginx/error.log
EOF
      ;;
    tls)
      cat <<'EOF'
openssl x509 -in cert.pem -noout -enddate -subject
openssl s_client -connect host:443 -servername example.com </dev/null
EOF
      ;;
    openresty)
      cat <<'EOF'
openresty -V
tail -n 200 /usr/local/openresty/nginx/logs/error.log
EOF
      ;;
    runtime)
      cat <<'EOF'
nginxtoolbox status --json
nginxtoolbox certs --json
nginxtoolbox logs -n 50 --json
EOF
      ;;
    related)
      cat <<'EOF'
nginxtoolbox related --json
nginxtoolbox related
EOF
      ;;
    *)
      nginx_suggest_action "$__topic" config sites logs tls openresty runtime related
      return "$SK_USAGE"
      ;;
  esac
  return 0
}

ngtb_cmd cheat "离线命令速查" "cheat [list|show TOPIC]" \
  --group "收集与工具" --risk low
