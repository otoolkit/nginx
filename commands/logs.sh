#!/usr/bin/env bash
#
# logs 子命令：统计 Nginx 错误日志级别并输出最近若干行（只读，默认截断）。

cmd_logs() {
  local __inst="" __json=0 __path="" __limit=10 __counts="" __emerg=0 __alert=0 __crit=0 __error=0 __warn=0 __notice=0 __total=0
  local __line="" __first=1 __trunc=""
  cli_opt_init
  cli_opt __inst --instance -i 1
  cli_opt __limit --limit -n 1
  cli_opt __json --json
  cli_opts "$@" || return $?
  app_conf_load || return $?
  nginx_instance_load "$__inst" || return $?
  __path=${SK_OPTS_LEFT[0]:-${NGTB_I_ERROR_LOG:-}}
  if [ -z "$__path" ]; then
    log_error "SKIP: 未配置错误日志路径（instance add --error-log 或 logs PATH）"
    return "$SK_PRECOND"
  fi
  [ -r "$__path" ] || { log_error "错误日志不可读: $__path"; return "$SK_PRECOND"; }
  nginx_is_number "$__limit" || { log_error "limit 必须为非负整数: $__limit"; return "$SK_USAGE"; }
  __counts=$(awk '
    {
      line = tolower($0)
      if (line ~ /\[emerg\]/) e++
      else if (line ~ /\[alert\]/) a++
      else if (line ~ /\[crit\]/) c++
      else if (line ~ /\[error\]/) er++
      else if (line ~ /\[warn\]/) w++
      else if (line ~ /\[notice\]/) n++
    }
    END { printf "%d %d %d %d %d %d\n", e+0, a+0, c+0, er+0, w+0, n+0 }
  ' "$__path")
  set -- $__counts
  __emerg=${1:-0}; __alert=${2:-0}; __crit=${3:-0}; __error=${4:-0}; __warn=${5:-0}; __notice=${6:-0}
  __total=$(wc -l < "$__path" 2>/dev/null | tr -d '[:space:]')
  [ -n "$__total" ] || __total=0
  if [ "$__json" = "1" ]; then
    printf '{"path":"%s","total":%s,"levels":{"emerg":%s,"alert":%s,"crit":%s,"error":%s,"warn":%s,"notice":%s},"tail":[' \
      "$(nginx_json_escape "$__path")" "$__total" "$__emerg" "$__alert" "$__crit" "$__error" "$__warn" "$__notice"
    if [ "$__limit" -gt 0 ] 2>/dev/null; then
      while IFS= read -r __line; do
        [ -n "$__line" ] || continue
        __trunc=$(printf '%s' "$__line" | awk '{ if (length($0) > 240) print substr($0, 1, 240); else print }')
        if [ "$__first" = "1" ]; then __first=0; else printf ','; fi
        printf '"%s"' "$(nginx_json_escape "$__trunc")"
      done <<EOF
$(tail -n "$__limit" "$__path" 2>/dev/null)
EOF
    fi
    printf ']}\n'
  else
    printf 'path: %s\n' "$__path"
    printf 'total: %s\n' "$__total"
    printf 'levels: emerg=%s alert=%s crit=%s error=%s warn=%s notice=%s\n' "$__emerg" "$__alert" "$__crit" "$__error" "$__warn" "$__notice"
    if [ "$__limit" -gt 0 ] 2>/dev/null; then
      printf '%s\n' '-- recent --'
      tail -n "$__limit" "$__path" 2>/dev/null | awk '{ if (length($0) > 240) print substr($0, 1, 240); else print }'
    fi
  fi
  return 0
}

ngtb_cmd logs "汇总错误日志级别并输出最近若干行（只读）" "logs [PATH] [-n LIMIT] [-i INSTANCE] [--json]" \
  --group "巡检与诊断" --risk low
