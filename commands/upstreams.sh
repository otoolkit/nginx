#!/usr/bin/env bash
#
# upstreams 子命令：解析 upstream 块及后端 server 列表（只读）。

cmd_upstreams() {
  local __inst="" __json=0 __conf="" __schema="" __rows="" __name="" __srvs="" __s="" __sj="" __first=1 __oldifs=""
  cli_opt_init
  cli_opt __inst --instance -i 1
  cli_opt __json --json
  cli_opts "$@" || return $?
  app_conf_load || return $?
  nginx_instance_load "$__inst" || return $?
  __conf="$NGTB_I_CONF"
  [ -n "$__conf" ] && [ -r "$__conf" ] || { log_error "配置文件不存在或不可读: $__conf"; return "$SK_PRECOND"; }
  __schema=$(nginx_conf_load_effective "$__conf") || return "$SK_ERR"
  __rows=$(awk '
    function trim(s) { gsub(/^[ \t]+|[ \t]+$/, "", s); return s }
    BEGIN { in_up = 0 }
    {
      line = $0
      sub(/#.*/, "", line)
      sub(/\r$/, "", line)
      if (line ~ /^[ \t]*$/) next
      if (!in_up) {
        if (line ~ /^[ \t]*upstream[ \t]+[^[:space:]{]+[ \t]*\{/) {
          name = line
          sub(/^[ \t]*upstream[ \t]+/, "", name)
          sub(/[ \t]*\{.*/, "", name)
          in_up = 1; depth = 0; srvs = ""
        }
      }
      if (in_up) {
        o = gsub(/\{/, "{", line)
        c = gsub(/\}/, "}", line)
        depth += o - c
        if (line ~ /^[ \t]*server[ \t]+[^;]+;/) {
          s = line
          sub(/^[ \t]*server[ \t]+/, "", s)
          sub(/[ \t]*;.*/, "", s)
          if (srvs != "") srvs = srvs ","
          srvs = srvs trim(s)
        }
        if (depth <= 0) { print name "\t" srvs; in_up = 0 }
      }
    }
  ' <<EOF
$__schema
EOF
)
  if [ "$__json" = "1" ]; then
    printf '['
    while IFS=$'\t' read -r __name __srvs; do
      [ -n "$__name" ] || continue
      if [ "$__first" = "1" ]; then __first=0; else printf ','; fi
      __sj=""
      __oldifs=$IFS
      IFS=,
      for __s in $__srvs; do
        [ -n "$__s" ] || continue
        [ -n "$__sj" ] && __sj="$__sj,"
        __sj="$__sj\"$(nginx_json_escape "$__s")\""
      done
      IFS=$__oldifs
      printf '{"name":"%s","servers":[%s]}' "$(nginx_json_escape "$__name")" "$__sj"
    done <<EOF
$__rows
EOF
    printf ']\n'
  else
    printf 'UPSTREAM\tSERVERS\n'
    printf '%s\n' "$__rows" | awk -F '\t' 'NF { printf "%s\t%s\n", $1, $2 }'
  fi
  return 0
}

ngtb_cmd upstreams "列出 upstream 块与后端 server" "upstreams [-i INSTANCE] [--json]" \
  --group "巡检与诊断" --risk low
