#!/usr/bin/env bash
#
# health 子命令：基础健康巡检（--json 输出单行 JSON 汇总）。

cmd_health() {
  local __json=0 __scope="" __rc=0 __h_dir="" __h_count=0 __h_log=""
  cli_opt_init
  cli_opt __json --json
  cli_opts "$@" || return $?
  app_conf_load || return $?
  __scope=${SK_OPTS_LEFT[0]:-all}
  case "$__scope" in all | config | instance | runtime) ;; *) nginx_suggest_action "$__scope" all config instance runtime; return "$SK_USAGE" ;; esac
  if [ "$__json" = "1" ]; then NGTB_CHECK_QUIET=1; export NGTB_CHECK_QUIET; fi
  nginx_check_begin "Nginx/OpenResty 健康巡检"
  if [ -n "${SHELLKIT_ROOT:-}" ] && [ -r "$SHELLKIT_ROOT/lib/bootstrap.sh" ]; then nginx_check_ok "shellkit 已加载: ${SHELLKIT_ROOT}"; else nginx_check_fail "shellkit 未加载"; fi
  if [ -f "${NGTB_ROOT:-$APP_ROOT}/VERSION" ]; then nginx_check_ok "工程版本文件存在: $(tr -d '[:space:]' <"${NGTB_ROOT:-$APP_ROOT}/VERSION" 2>/dev/null || printf '?')"; else nginx_check_fail "缺少 VERSION 文件"; fi
  __h_dir=$(nginx_instance_dir) || __h_dir=""
  if [ -d "$__h_dir" ]; then __h_count=$(find "$__h_dir" -maxdepth 1 -name '*.conf' 2>/dev/null | nginx_count_lines); fi
  if [ "$__h_count" -gt 0 ]; then nginx_check_ok "已注册实例配置: ${__h_count} 个"; else nginx_check_skip "尚未注册实例（nginxtoolbox instance add NAME）"; fi
  if nginx_client_available; then nginx_check_ok "客户端可用: $(nginx_client_bin 2>/dev/null || printf '?')"; else nginx_check_skip "未安装可用客户端（离线环境下相关功能跳过）"; fi
  __h_log=$(nginx_conf NGTB_LOG_DIR "${HOME}/.local/share/nginxtoolbox/logs")
  if [ -d "$__h_log" ] && [ -w "$__h_log" ]; then nginx_check_ok "日志目录可写: $__h_log"; else nginx_check_warn "日志目录不可写: $__h_log"; fi
  nginx_check_end || __rc=$?
  if [ "$__json" = "1" ]; then nginx_check_summary_json; fi
  unset NGTB_CHECK_QUIET
  return "$__rc"
}

ngtb_cmd health "健康巡检（--json 单行汇总）" "health [all|config|instance|runtime] [--json]" \
  --group "巡检与诊断" --risk low
