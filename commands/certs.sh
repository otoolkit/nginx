#!/usr/bin/env bash
#
# certs 子命令：检查配置中 ssl_certificate 证书的有效期与主体（只读）。

cmd_certs() {
  local __inst="" __json=0 __conf="" __schema="" __paths="" __p="" __bin="" __subj="" __issuer="" __notafter="" __valid="false" __first=1
  cli_opt_init
  cli_opt __inst --instance -i 1
  cli_opt __json --json
  cli_opts "$@" || return $?
  app_conf_load || return $?
  nginx_instance_load "$__inst" || return $?
  __conf="$NGTB_I_CONF"
  [ -n "$__conf" ] && [ -r "$__conf" ] || { log_error "配置文件不存在或不可读: $__conf"; return "$SK_PRECOND"; }
  __schema=$(nginx_conf_load_effective "$__conf") || return "$SK_ERR"
  __paths=$(awk '
    /^[ \t]*ssl_certificate[ \t]+/ {
      line = $0; sub(/#.*/, "", line)
      sub(/^[ \t]*ssl_certificate[ \t]+/, "", line)
      sub(/;.*/, "", line); gsub(/^[ \t]+|[ \t]+$/, "", line); gsub(/"/, "", line)
      if (line != "" && !seen[line]++) print line
    }
  ' <<EOF
$__schema
EOF
)
  if [ -z "$__paths" ]; then
    log_error "未找到 ssl_certificate 配置"
    if [ "$__json" = "1" ]; then printf '{"instance":"%s","certificates":[]}\n' "$(nginx_json_escape "$NGTB_I_NAME")"; fi
    return "$SK_PRECOND"
  fi
  __bin=$(nginx_which openssl) || { log_error "缺少工具: openssl"; return "$SK_PRECOND"; }
  if [ "$__json" = "1" ]; then
    printf '['
  else
    printf 'PATH\tSUBJECT\tISSUER\tNOT_AFTER\tVALID\n'
  fi
  while IFS= read -r __p; do
    [ -n "$__p" ] || continue
    [ -r "$__p" ] || { log_warn "证书文件不可读，跳过: $__p"; continue; }
    if ! "$__bin" x509 -in "$__p" -noout -subject -issuer -enddate >/dev/null 2>&1; then
      log_warn "证书解析失败，跳过: $__p"; continue
    fi
    __subj=$("$__bin" x509 -in "$__p" -noout -subject 2>/dev/null | sed -n 's/^subject=//p')
    __issuer=$("$__bin" x509 -in "$__p" -noout -issuer 2>/dev/null | sed -n 's/^issuer=//p')
    __notafter=$("$__bin" x509 -in "$__p" -noout -enddate 2>/dev/null | sed -n 's/^notAfter=//p')
    if "$__bin" x509 -in "$__p" -noout -checkend 0 >/dev/null 2>&1; then __valid="true"; else __valid="false"; fi
    if [ "$__json" = "1" ]; then
      if [ "$__first" = "1" ]; then __first=0; else printf ','; fi
      printf '{"path":"%s","subject":"%s","issuer":"%s","not_after":"%s","valid":%s}' \
        "$(nginx_json_escape "$__p")" "$(nginx_json_escape "$__subj")" "$(nginx_json_escape "$__issuer")" "$(nginx_json_escape "$__notafter")" "$__valid"
    else
      printf '%s\t%s\t%s\t%s\t%s\n' "$__p" "$__subj" "$__issuer" "$__notafter" "$__valid"
    fi
  done <<EOF
$__paths
EOF
  if [ "$__json" = "1" ]; then printf ']\n'; fi
  return 0
}

ngtb_cmd certs "检查 ssl_certificate 证书有效期与主体（只读）" "certs [-i INSTANCE] [--json]" \
  --group "巡检与诊断" --risk low
