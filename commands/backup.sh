#!/usr/bin/env bash
#
# backup 子命令：Nginx 配置备份（create/list/verify）。

cmd_backup() {
  local __inst="" __json=0 __act="" __dir="" __root="" __conf="" __cdir="" __sha="" __first=1
  cli_opt_init
  cli_opt __inst --instance -i 1
  cli_opt __json --json
  cli_opts "$@" || return $?
  app_conf_load || return $?
  __act=${SK_OPTS_LEFT[0]:-list}
  case "$__act" in
    create)
      nginx_instance_load "$__inst" || return $?
      __conf="$NGTB_I_CONF"
      [ -n "$__conf" ] && [ -r "$__conf" ] || { log_error "配置文件不存在或不可读: $__conf"; return "$SK_PRECOND"; }
      __cdir=$(dirname "$__conf")
      nginx_backup_root __root
      fs_ensure_dir "$__root" 700 || return "$SK_ERR"
      __dir="$__root/$NGTB_I_NAME-$(nginx_ts)"
      fs_ensure_dir "$__dir" 700 || return "$SK_ERR"
      tar -czf "$__dir/config.tar.gz" -C "$__cdir" . || { log_error "创建备份归档失败"; return "$SK_ERR"; }
      __sha=$(nginx_sha256_file "$__dir/config.tar.gz") || { log_error "缺少 sha256 工具"; return "$SK_PRECOND"; }
      printf '{"instance":"%s","conf":"%s","conf_dir":"%s","created_at":"%s","archive":"config.tar.gz","sha256":"%s"}\n' \
        "$(nginx_json_escape "$NGTB_I_NAME")" "$(nginx_json_escape "$__conf")" "$(nginx_json_escape "$__cdir")" "$(date '+%Y-%m-%dT%H:%M:%S%z')" "$__sha" >"$__dir/manifest.json"
      log_ok "配置备份已创建: $__dir"
      printf '%s\n' "$__dir"
      ;;
    list)
      nginx_backup_root __root
      if [ "$__json" = "1" ]; then
        printf '['
        if [ -d "$__root" ]; then
          while IFS= read -r __dir; do
            [ -n "$__dir" ] || continue
            if [ "$__first" = "1" ]; then __first=0; else printf ','; fi
            printf '{"path":"%s","instance":"%s","created_at":"%s"}' \
              "$(nginx_json_escape "$__dir")" "$(nginx_json_escape "$(nginx_backup_manifest_get "$__dir" instance 2>/dev/null || true)")" \
              "$(nginx_json_escape "$(nginx_backup_manifest_get "$__dir" created_at 2>/dev/null || true)")"
          done <<EOF
$(find "$__root" -mindepth 1 -maxdepth 1 -type d 2>/dev/null | sort)
EOF
        fi
        printf ']\n'
      else
        if [ -d "$__root" ]; then find "$__root" -mindepth 1 -maxdepth 1 -type d 2>/dev/null | sort; fi
      fi
      ;;
    verify)
      __dir=${SK_OPTS_LEFT[1]:-}
      [ -n "$__dir" ] || { log_error "用法: nginxtoolbox backup verify DIR"; return "$SK_USAGE"; }
      nginx_backup_verify "$__dir" || return $?
      log_ok "备份校验通过: $__dir"
      if [ "$__json" = "1" ]; then printf '{"verified":true,"path":"%s"}\n' "$(nginx_json_escape "$__dir")"; else printf 'ok\n'; fi
      ;;
    *) nginx_suggest_action "$__act" create list verify; return "$SK_USAGE" ;;
  esac
  return 0
}

ngtb_cmd backup "Nginx 配置备份（create/list/verify DIR）" "backup [create|list|verify DIR] [-i INSTANCE] [--json]" \
  --group "备份与恢复" --risk low
