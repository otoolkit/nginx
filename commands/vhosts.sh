#!/usr/bin/env bash
#
# vhosts 子命令：解析 server 块的 listen/server_name/root/ssl_certificate（只读）。

cmd_vhosts() {
  local __inst="" __json=0 __conf="" __schema="" __rows="" __line="" __listen="" __sn="" __root="" __cert="" __first=1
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
    BEGIN { in_srv = 0; n = 0 }
    {
      line = $0
      sub(/#.*/, "", line)
      sub(/\r$/, "", line)
      if (line ~ /^[ \t]*$/) next
      if (!in_srv) {
        if (line ~ /^[ \t]*server[ \t]*\{/) {
          in_srv = 1; depth = 0; n++
          listen[n] = ""; sn[n] = ""; root[n] = ""; cert[n] = ""
        }
      }
      if (in_srv) {
        o = gsub(/\{/, "{", line)
        c = gsub(/\}/, "}", line)
        depth += o - c
        if (line ~ /^[ \t]*listen[ \t]+/) { v = line; sub(/^[ \t]*listen[ \t]+/, "", v); sub(/;.*/, "", v); listen[n] = trim(v) }
        else if (line ~ /^[ \t]*server_name[ \t]+/) { v = line; sub(/^[ \t]*server_name[ \t]+/, "", v); sub(/;.*/, "", v); sn[n] = trim(v) }
        else if (line ~ /^[ \t]*root[ \t]+/) { v = line; sub(/^[ \t]*root[ \t]+/, "", v); sub(/;.*/, "", v); root[n] = trim(v) }
        else if (line ~ /^[ \t]*ssl_certificate[ \t]+/) { v = line; sub(/^[ \t]*ssl_certificate[ \t]+/, "", v); sub(/;.*/, "", v); cert[n] = trim(v) }
        if (depth <= 0) in_srv = 0
      }
    }
    END { for (i = 1; i <= n; i++) print listen[i] "|" sn[i] "|" root[i] "|" cert[i] }
  ' <<EOF
$__schema
EOF
)
  if [ "$__json" = "1" ]; then
    printf '['
    # 用非空白分隔符 |：IFS 为制表符时连续空字段会被 read 合并，
    # 导致「有证书无 root」的 vhost 把证书路径读进 root、ssl_certificate 变空。
    while IFS='|' read -r __listen __sn __root __cert; do
      [ -n "$__listen$__sn$__root$__cert" ] || continue
      if [ "$__first" = "1" ]; then __first=0; else printf ','; fi
      printf '{"listen":"%s","server_name":"%s","root":"%s","ssl_certificate":"%s"}' \
        "$(nginx_json_escape "$__listen")" "$(nginx_json_escape "$__sn")" "$(nginx_json_escape "$__root")" "$(nginx_json_escape "$__cert")"
    done <<EOF
$__rows
EOF
    printf ']\n'
  else
    printf 'LISTEN\tSERVER_NAME\tROOT\tSSL_CERTIFICATE\n'
    printf '%s\n' "$__rows" | awk -F'|' 'NF { printf "%s\t%s\t%s\t%s\n", $1, $2, $3, $4 }'
  fi
  return 0
}

ngtb_cmd vhosts "列出 server 块（listen/server_name/root/证书）" "vhosts [-i INSTANCE] [--json]" \
  --group "巡检与诊断" --risk low
