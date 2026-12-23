#!/usr/bin/env bash
#
# status 子命令：读取 stub_status 运行时指标（只读）。

cmd_status() {
  local __inst="" __json=0 __url="" __body="" __active="" __acc="" __han="" __req="" __rd="" __wr="" __wt=""
  cli_opt_init
  cli_opt __inst --instance -i 1
  cli_opt __json --json
  cli_opts "$@" || return $?
  app_conf_load || return $?
  nginx_instance_load "$__inst" || return $?
  __url="$NGTB_I_STATUS_URL"
  if [ -z "$__url" ]; then
    log_error "SKIP: 实例未配置 stub_status URL（instance add --status-url）"
    if [ "$__json" = "1" ]; then printf '{"available":false,"instance":"%s"}\n' "$(nginx_json_escape "$NGTB_I_NAME")"; fi
    return "$SK_PRECOND"
  fi
  __body=$(nginx_curl_get "$__url") || { log_error "stub_status 请求失败: $__url"; if [ "$__json" = "1" ]; then printf '{"available":false,"instance":"%s"}\n' "$(nginx_json_escape "$NGTB_I_NAME")"; fi; return "$SK_NET"; }
  __active=$(printf '%s\n' "$__body" | awk '/Active connections:/ { print $3; exit }')
  set -- $(printf '%s\n' "$__body" | awk '/^[[:space:]]*[0-9]+[[:space:]]+[0-9]+[[:space:]]+[0-9]+[[:space:]]*$/ { print $1, $2, $3; exit }')
  __acc=${1:-0}; __han=${2:-0}; __req=${3:-0}
  __rd=$(printf '%s\n' "$__body" | awk '/Reading:/ { print $2; exit }')
  __wr=$(printf '%s\n' "$__body" | awk '/Reading:/ { print $4; exit }')
  __wt=$(printf '%s\n' "$__body" | awk '/Reading:/ { print $6; exit }')
  if [ "$__json" = "1" ]; then
    printf '{"available":true,"instance":"%s","active":%s,"accepts":%s,"handled":%s,"requests":%s,"reading":%s,"writing":%s,"waiting":%s}\n' \
      "$(nginx_json_escape "$NGTB_I_NAME")" "${__active:-0}" "${__acc:-0}" "${__han:-0}" "${__req:-0}" "${__rd:-0}" "${__wr:-0}" "${__wt:-0}"
  else
    printf 'instance: %s\n' "$NGTB_I_NAME"
    printf 'active: %s\n' "${__active:-?}"
    printf 'accepts: %s\n' "${__acc:-?}"
    printf 'handled: %s\n' "${__han:-?}"
    printf 'requests: %s\n' "${__req:-?}"
    printf 'reading: %s\n' "${__rd:-?}"
    printf 'writing: %s\n' "${__wr:-?}"
    printf 'waiting: %s\n' "${__wt:-?}"
  fi
  return 0
}

ngtb_cmd status "读取 stub_status 运行时指标（只读）" "status [-i INSTANCE] [--json]" \
  --group "巡检与诊断" --risk low
