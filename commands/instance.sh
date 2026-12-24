#!/usr/bin/env bash
#
# instance 子命令：实例配置管理（KEY=VALUE；不 source）。

cmd_instance() {
  local __act=""
  cli_opt_init
  cli_opt __inst_flavor --flavor 1
  cli_opt __inst_env --env 1
  cli_opt __inst_prefix --prefix 1
  cli_opt __inst_conf --conf 1
  cli_opt __inst_pid_file --pid-file 1
  cli_opt __inst_status_url --status-url 1
  cli_opt __inst_access_log --access-log 1
  cli_opt __inst_error_log --error-log 1
  cli_opt __inst_deployment --deployment 1
  cli_opt __inst_service --service 1
  cli_opt __inst_bin --bin 1
  cli_opt __inst_tags --tags 1
  cli_opt __inst_yes --yes -y
  cli_opt __inst_force --force -f
  cli_opts "$@" || return $?
  __act=${SK_OPTS_LEFT[0]:-list}
  case "$__act" in
    list) _ngtb_inst_list ;;
    path) nginx_instance_dir ;;
    show) _ngtb_inst_show "${SK_OPTS_LEFT[1]:-}" ;;
    add) _ngtb_inst_add "${SK_OPTS_LEFT[1]:-}" ;;
    use) _ngtb_inst_use "${SK_OPTS_LEFT[1]:-}" ;;
    current) _ngtb_inst_current ;;
    remove) _ngtb_inst_remove "${SK_OPTS_LEFT[1]:-}" ;;
    validate) _ngtb_inst_validate "${SK_OPTS_LEFT[1]:-}" ;;
    *)
      nginx_suggest_action "$__act" list path show add use current remove validate
      return "$SK_USAGE"
      ;;
  esac
  return $?
}

_ngtb_inst_list() {
  local __d="" __c="" __f="" __n=""
  __d=$(nginx_instance_dir) || return $?
  __c=$(nginx_instance_current 2>/dev/null || true)
  printf '%-20s %s\n' NAME STATUS
  if [ -d "$__d" ]; then
    for __f in "$__d"/*.conf; do
      [ -e "$__f" ] || continue
      __n=$(basename "$__f" .conf)
      if [ "$__n" = "$__c" ]; then printf '%-20s %s\n' "$__n" "current"; else printf '%-20s %s\n' "$__n" ""; fi
    done
  fi
  return 0
}

_ngtb_inst_show() {
  local __n=${1:-} __f=""
  [ -n "$__n" ] || { log_error "用法: nginxtoolbox instance show NAME"; return "$SK_USAGE"; }
  __f=$(nginx_instance_file "$__n") || { log_error "实例名非法: $__n"; return "$SK_USAGE"; }
  [ -r "$__f" ] || { log_error "实例不存在: $__n"; return "$SK_PRECOND"; }
  cat "$__f"
  return 0
}

_ngtb_inst_add() {
  local __name=${1:-} __dir="" __file="" __content=""
  [ -n "$__name" ] || { log_error "用法: nginxtoolbox instance add NAME [选项]"; return "$SK_USAGE"; }
  nginx_instance_valid_name "$__name" || { log_error "实例名非法: $__name"; return "$SK_USAGE"; }
  __dir=$(nginx_instance_dir) || return $?
  __file=$(nginx_instance_file "$__name") || { log_error "实例名非法: $__name"; return "$SK_USAGE"; }
  if [ -e "$__file" ] && [ "${__inst_force:-}" != "1" ]; then log_error "实例已存在: ${__name}（加 --force 覆盖）"; return "$SK_PRECOND"; fi
  local __v_flavor="${__inst_flavor:-auto}"
  local __v_env="${__inst_env:-}"
  local __v_prefix="${__inst_prefix:-/etc/nginx}"
  local __v_conf="${__inst_conf:-/etc/nginx/nginx.conf}"
  local __v_pid_file="${__inst_pid_file:-/run/nginx.pid}"
  local __v_status_url="${__inst_status_url:-}"
  local __v_access_log="${__inst_access_log:-/var/log/nginx/access.log}"
  local __v_error_log="${__inst_error_log:-/var/log/nginx/error.log}"
  local __v_deployment="${__inst_deployment:-systemd}"
  local __v_service="${__inst_service:-nginx}"
  local __v_bin="${__inst_bin:-}"
  local __v_tags="${__inst_tags:-}"
  if [ -n "$__v_flavor" ]; then nginx_validated validate_single_line "$__v_flavor" || return $?; fi
  if [ -n "$__v_env" ]; then nginx_validated validate_single_line "$__v_env" || return $?; fi
  if [ -n "$__v_prefix" ]; then nginx_validated validate_single_line "$__v_prefix" || return $?; fi
  if [ -n "$__v_conf" ]; then nginx_validated validate_single_line "$__v_conf" || return $?; fi
  if [ -n "$__v_pid_file" ]; then nginx_validated validate_single_line "$__v_pid_file" || return $?; fi
  if [ -n "$__v_status_url" ]; then nginx_validated validate_single_line "$__v_status_url" || return $?; fi
  if [ -n "$__v_access_log" ]; then nginx_validated validate_single_line "$__v_access_log" || return $?; fi
  if [ -n "$__v_error_log" ]; then nginx_validated validate_single_line "$__v_error_log" || return $?; fi
  if [ -n "$__v_deployment" ]; then nginx_validated validate_single_line "$__v_deployment" || return $?; fi
  if [ -n "$__v_service" ]; then nginx_validated validate_single_line "$__v_service" || return $?; fi
  if [ -n "$__v_bin" ]; then nginx_validated validate_single_line "$__v_bin" || return $?; fi
  if [ -n "$__v_tags" ]; then nginx_validated validate_single_line "$__v_tags" || return $?; fi
  fs_ensure_dir "$__dir" 700 || return "$SK_ERR"
  __content=$(printf 'NGTB_FLAVOR=%s\nNGTB_ENV=%s\nNGTB_PREFIX=%s\nNGTB_CONF=%s\nNGTB_PID_FILE=%s\nNGTB_STATUS_URL=%s\nNGTB_ACCESS_LOG=%s\nNGTB_ERROR_LOG=%s\nNGTB_DEPLOYMENT=%s\nNGTB_SERVICE=%s\nNGTB_BIN=%s\nNGTB_TAGS=%s\n' "$__v_flavor" "$__v_env" "$__v_prefix" "$__v_conf" "$__v_pid_file" "$__v_status_url" "$__v_access_log" "$__v_error_log" "$__v_deployment" "$__v_service" "$__v_bin" "$__v_tags")
  fs_atomic_write "$__file" "$__content" 600 || return "$SK_ERR"
  log_ok "已保存实例配置: $__name"
  printf '%s\n' "$__file"
  return 0
}

_ngtb_inst_use() {
  local __n=${1:-} __f="" __d=""
  [ -n "$__n" ] || { log_error "用法: nginxtoolbox instance use NAME"; return "$SK_USAGE"; }
  __f=$(nginx_instance_file "$__n") || { log_error "实例名非法: $__n"; return "$SK_USAGE"; }
  [ -r "$__f" ] || { log_error "实例不存在: $__n"; return "$SK_PRECOND"; }
  __d=$(nginx_instance_dir) || return $?
  fs_atomic_write "$__d/.current" "$__n" 644 || return "$SK_ERR"
  log_ok "已切换当前实例: $__n"
  return 0
}

_ngtb_inst_current() {
  local __n=""
  __n=$(nginx_instance_current) || { log_error "未设置当前实例（nginxtoolbox instance use NAME）"; return "$SK_PRECOND"; }
  printf '%s\n' "$__n"
  return 0
}

_ngtb_inst_remove() {
  local __n=${1:-} __f="" __d="" __c=""
  [ -n "$__n" ] || { log_error "用法: nginxtoolbox instance remove NAME --yes"; return "$SK_USAGE"; }
  [ "${__inst_yes:-}" = "1" ] || { log_error "危险操作需显式 --yes: instance remove $__n"; return "$SK_PRECOND"; }
  __f=$(nginx_instance_file "$__n") || { log_error "实例名非法: $__n"; return "$SK_USAGE"; }
  [ -r "$__f" ] || { log_error "实例不存在: $__n"; return "$SK_PRECOND"; }
  __d=$(nginx_instance_dir) || return $?
  rm -f "$__f"
  __c=$(nginx_instance_current 2>/dev/null || true)
  if [ "$__c" = "$__n" ]; then rm -f "$__d/.current"; fi
  log_ok "已删除实例配置: $__n"
  return 0
}

_ngtb_inst_validate() {
  local __name=${1:-} __file="" __fail=0 __val=""
  [ -n "$__name" ] || __name=$(nginx_instance_current 2>/dev/null || true)
  [ -n "$__name" ] || { log_error "未指定实例（instance validate NAME 或先 instance use NAME）"; return "$SK_PRECOND"; }
  __file=$(nginx_instance_file "$__name") || { log_error "实例名非法: $__name"; return "$SK_USAGE"; }
  [ -r "$__file" ] || { log_error "实例不存在: $__name"; return "$SK_PRECOND"; }
  __val=$(nginx_profile_get "$__file" NGTB_CONF "")
  if [ -n "$__val" ]; then printf '[ OK ] CONF 已配置\n'; else printf '[FAIL] 缺少必填项 CONF\n'; __fail=$((__fail + 1)); fi
  if [ "$__fail" -gt 0 ]; then return "$SK_ERR"; fi
  log_ok "实例配置有效: $__name"
  return 0
}

ngtb_cmd instance "实例配置管理（list/show/add/use/current/remove/validate）" \
  "instance [list|path|show NAME|add NAME|use NAME|current|remove NAME --yes|validate [NAME]]" \
  --group "实例管理" --risk low
