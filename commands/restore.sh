#!/usr/bin/env bash
#
# restore 子命令：从配置备份恢复（默认演练；--apply 落盘，需 --yes；生产实例需 --confirm-production）。

cmd_restore() {
  local __inst="" __json=0 __apply=0 __yes=0 __confirm="" __dir="" __archive="" __target="" __entry="" __env=""
  cli_opt_init
  cli_opt __inst --instance -i 1
  cli_opt __apply --apply
  cli_opt __yes --yes -y
  cli_opt __confirm --confirm-production 1
  cli_opt __json --json
  cli_opts "$@" || return $?
  app_conf_load || return $?
  nginx_instance_load "$__inst" || return $?
  __dir=${SK_OPTS_LEFT[0]:-}
  [ -n "$__dir" ] || { log_error "用法: nginxtoolbox restore BACKUP_DIR [--apply --yes]"; return "$SK_USAGE"; }
  nginx_backup_verify "$__dir" || return $?
  __archive="$__dir/config.tar.gz"
  if [ -z "$NGTB_I_CONF" ]; then log_error "实例未配置 CONF，无法确定恢复目录"; return "$SK_PRECOND"; fi
  __target=$(dirname "$NGTB_I_CONF")
  while IFS= read -r __entry; do
    case "$__entry" in
      /* | *..*) log_error "备份包含非法路径: $__entry"; return 5 ;;
    esac
  done <<EOF
$(tar -tzf "$__archive" 2>/dev/null)
EOF
  if [ "$__apply" != "1" ]; then
    if [ "$__json" = "1" ]; then
      printf '{"applied":false,"instance":"%s","backup":"%s","target_dir":"%s"}\n' \
        "$(nginx_json_escape "$NGTB_I_NAME")" "$(nginx_json_escape "$__dir")" "$(nginx_json_escape "$__target")"
    else
      printf 'mode: dry-run\n'
      printf 'instance: %s\n' "$NGTB_I_NAME"
      printf 'backup: %s\n' "$__dir"
      printf 'target_dir: %s\n' "$__target"
      printf '%s\n' '加 --apply --yes 才会写入配置（生产实例还需 --confirm-production NAME）'
    fi
    return 0
  fi
  [ "$__yes" = "1" ] || { log_error "危险操作需显式 --yes: restore $__dir"; return "$SK_PRECOND"; }
  __env="$NGTB_I_ENV"
  case "$__env" in
    production | prod | online)
      if [ "$__confirm" != "$NGTB_I_NAME" ]; then
        log_error "生产实例恢复需 --confirm-production $NGTB_I_NAME"
        return "$SK_PRECOND"
      fi
      ;;
  esac
  fs_ensure_dir "$__target" 755 || return "$SK_ERR"
  if [ -d "$__target" ] && [ -n "$(ls -A "$__target" 2>/dev/null)" ]; then
    cp -a "$__target" "${__target}.bak.$(nginx_ts)" 2>/dev/null || log_warn "当前配置安全副本创建失败"
  fi
  tar -xzf "$__archive" -C "$__target" || { log_error "恢复配置失败"; return "$SK_ERR"; }
  log_ok "配置已恢复: $__target"
  if [ "$__json" = "1" ]; then
    printf '{"applied":true,"instance":"%s","backup":"%s","target_dir":"%s"}\n' \
      "$(nginx_json_escape "$NGTB_I_NAME")" "$(nginx_json_escape "$__dir")" "$(nginx_json_escape "$__target")"
  else
    printf 'applied: %s -> %s\n' "$__dir" "$__target"
  fi
  return 0
}

ngtb_cmd restore "从配置备份恢复（默认演练；--apply --yes 落盘）" "restore BACKUP_DIR [-i INSTANCE] [--apply] [--yes] [--confirm-production NAME] [--json]" \
  --group "备份与恢复" --risk high
