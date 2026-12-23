#!/usr/bin/env bash
#
# nginx_query.sh —— NginxToolbox 领域辅助层：实例装载、配置展开、外部命令查找。

# nginx_which TOOL —— 按 deps 约定顺序查找客户端：OTOOLKIT_DEPS_DIR → 本工程 deps → 配置 → PATH
nginx_which() {
  local __t=${1:-} __base="" __cand=""
  [ -n "$__t" ] || return 1
  case "$__t" in
    */*) [ -x "$__t" ] && { printf '%s\n' "$__t"; return 0; }; return 1 ;;
  esac
  for __base in "${OTOOLKIT_DEPS_DIR:-}" "${NGTB_HOME:-}/deps" "$(nginx_conf NGTB_DEPS_DIR "")"; do
    [ -n "$__base" ] || continue
    __cand="$__base/bin/$__t"
    if [ -x "$__cand" ]; then printf '%s\n' "$__cand"; return 0; fi
  done
  __cand=$(command -v "$__t" 2>/dev/null) || __cand=""
  if [ -n "$__cand" ]; then printf '%s\n' "$__cand"; return 0; fi
  return 1
}

# nginx_instance_load [NAME] —— 解析并加载当前实例到 NGTB_I_* 全局变量
nginx_instance_load() {
  local __want=${1:-} __cur="" __name="" __file=""
  if [ -n "$__want" ]; then
    __name="$__want"
  else
    __cur=$(nginx_instance_current 2>/dev/null) || { log_error "未设置当前实例（nginxtoolbox instance use NAME）"; return "$SK_PRECOND"; }
    __name="$__cur"
  fi
  __file=$(nginx_instance_file "$__name") || { log_error "实例名非法: $__name"; return "$SK_USAGE"; }
  [ -r "$__file" ] || { log_error "实例不存在: $__name"; return "$SK_PRECOND"; }
  NGTB_I_NAME="$__name"
  NGTB_I_FILE="$__file"
  NGTB_I_CONF=$(nginx_profile_get "$__file" NGTB_CONF "")
  NGTB_I_STATUS_URL=$(nginx_profile_get "$__file" NGTB_STATUS_URL "")
  NGTB_I_ERROR_LOG=$(nginx_profile_get "$__file" NGTB_ERROR_LOG "")
  NGTB_I_PREFIX=$(nginx_profile_get "$__file" NGTB_PREFIX "")
  NGTB_I_BIN=$(nginx_profile_get "$__file" NGTB_BIN "")
  NGTB_I_ENV=$(nginx_profile_get "$__file" NGTB_ENV "")
  return 0
}

# nginx_conf_expand FILE —— 递归展开 include，结果追加到全局 NGTB_CONF_EXPANDED
nginx_conf_expand() {
  local __file=${1:-} __dir="" __line="" __inc="" __f=""
  [ -r "$__file" ] || return 1
  __dir=$(dirname -- "$__file")
  while IFS= read -r __line || [ -n "$__line" ]; do
    case "$__line" in
      [[:space:]]*include[[:space:]]*)
        __inc=${__line#*include}
        __inc=${__inc%%;*}
        __inc=$(printf '%s' "$__inc" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//' | tr -d '"')
        [ -n "$__inc" ] || continue
        case "$__inc" in
          /*) ;;
          *) __inc="$__dir/$__inc" ;;
        esac
        for __f in $__inc; do
          [ -r "$__f" ] && nginx_conf_expand "$__f"
        done
        ;;
      *)
        NGTB_CONF_EXPANDED="${NGTB_CONF_EXPANDED}${__line}
"
        ;;
    esac
  done < "$__file"
  return 0
}

# nginx_conf_load_effective FILE —— 输出展开后的配置文本
nginx_conf_load_effective() {
  NGTB_CONF_EXPANDED=""
  nginx_conf_expand "${1:-}" || return 1
  printf '%s' "$NGTB_CONF_EXPANDED"
  return 0
}

nginx_conf_counts() {
  awk '
    /^[[:space:]]*server[[:space:]]*\{/ { s++ }
    /^[[:space:]]*upstream[[:space:]]+[^[:space:]{]+[[:space:]]*\{/ { u++ }
    END { printf "%d %d\n", s + 0, u + 0 }
  ' <<EOF
${1:-}
EOF
}

nginx_curl_get() {
  local __url=${1:-} __bin="" __out="" __rc=0
  [ -n "$__url" ] || return "$SK_USAGE"
  __bin=$(nginx_which curl) || { log_error "缺少工具: curl"; return "$SK_PRECOND"; }
  __out=$(run_timeout 8 "$__bin" -fsS --max-time 5 "$__url" 2>/dev/null) || __rc=$?
  [ "$__rc" -eq 0 ] || return "$SK_NET"
  printf '%s' "$__out"
  return 0
}
