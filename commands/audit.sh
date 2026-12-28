#!/usr/bin/env bash
#
# audit 子命令：配置安全基线审计（只读）。

cmd_audit() {
  local __inst="" __json=0 __conf="" __schema="" __findings="" __sev="" __id="" __msg="" __warn=0 __fail=0 __first=1
  cli_opt_init
  cli_opt __inst --instance -i 1
  cli_opt __json --json
  cli_opts "$@" || return $?
  app_conf_load || return $?
  nginx_instance_load "$__inst" || return $?
  __conf="$NGTB_I_CONF"
  [ -n "$__conf" ] && [ -r "$__conf" ] || { log_error "配置文件不存在或不可读: $__conf"; return "$SK_PRECOND"; }
  __schema=$(nginx_conf_load_effective "$__conf") || return "$SK_ERR"
  __findings=$(awk '
    function add(s, id, m) { n++; sev[n] = s; fid[n] = id; fmsg[n] = m }
    {
      line = $0
      if (line ~ /^[ \t]*server_tokens[ \t]+off[ \t]*;/) off = 1
      if (line ~ /^[ \t]*server_tokens[ \t]+on[ \t]*;/) on = 1
      if (line ~ /^[ \t]*autoindex[ \t]+on[ \t]*;/) add("warn", "autoindex", "存在 autoindex on，可能暴露目录列表")
      if (line ~ /^[ \t]*ssl_protocols[ \t]/ && line ~ /SSLv[23]|TLSv1([^.]|$)|TLSv1\.1/) add("fail", "ssl_protocols", "ssl_protocols 包含已废弃协议（SSLv2/SSLv3/TLSv1/TLSv1.1）")
    }
    END {
      if (!off) {
        if (on) add("warn", "server_tokens", "server_tokens 显式为 on，建议关闭 ")
        else add("warn", "server_tokens", "未显式设置 server_tokens off，响应头会暴露版本")
      }
      for (i = 1; i <= n; i++) print sev[i] "\t" fid[i] "\t" fmsg[i]
    }
  ' <<EOF
$__schema
EOF
)
  while IFS=$'\t' read -r __sev __id __msg; do
    [ -n "$__sev" ] || continue
    case "$__sev" in warn) __warn=$((__warn + 1)) ;; fail) __fail=$((__fail + 1)) ;; esac
  done <<EOF
$__findings
EOF
  if [ "$__json" = "1" ]; then
    printf '{"instance":"%s","findings":[' "$(nginx_json_escape "$NGTB_I_NAME")"
    while IFS=$'\t' read -r __sev __id __msg; do
      [ -n "$__sev" ] || continue
      if [ "$__first" = "1" ]; then __first=0; else printf ','; fi
      printf '{"id":"%s","severity":"%s","message":"%s"}' "$(nginx_json_escape "$__id")" "$__sev" "$(nginx_json_escape "$__msg")"
    done <<EOF
$__findings
EOF
    printf '],"summary":{"warn":%s,"fail":%s}}\n' "$__warn" "$__fail"
  else
    while IFS=$'\t' read -r __sev __id __msg; do
      [ -n "$__sev" ] || continue
      printf '[%s] %s: %s\n' "$__sev" "$__id" "$__msg"
    done <<EOF
$__findings
EOF
    printf 'summary: warn=%s fail=%s\n' "$__warn" "$__fail"
  fi
  return 0
}

ngtb_cmd audit "配置安全基线审计（只读）" "audit [-i INSTANCE] [--json]" \
  --group "巡检与诊断" --risk low
