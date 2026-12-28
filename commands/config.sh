#!/usr/bin/env bash
#
# config 子命令：查看实例配置摘要与语法校验结果（只读）。

cmd_config() {
  local __inst="" __json=0 __conf="" __schema="" __valid="null" __bin="" __srv=0 __up=0 __counts=""
  cli_opt_init
  cli_opt __inst --instance -i 1
  cli_opt __json --json
  cli_opts "$@" || return $?
  app_conf_load || return $?
  nginx_instance_load "$__inst" || return $?
  __conf="$NGTB_I_CONF"
  [ -n "$__conf" ] || { log_error "实例未配置 CONF"; return "$SK_PRECOND"; }
  [ -r "$__conf" ] || { log_error "配置文件不可读: $__conf"; return "$SK_PRECOND"; }
  __schema=$(nginx_conf_load_effective "$__conf") || { log_error "配置展开失败: $__conf"; return "$SK_ERR"; }
  __counts=$(nginx_conf_counts "$__schema")
  __srv=${__counts%% *}
  __up=${__counts##* }
  # 优先实例 profile 的 NGTB_BIN（--bin），其次 PATH 中的 nginx/openresty
  if __bin=$(nginx_bin_resolve "$NGTB_I_FILE" 2>/dev/null); then
    if run_timeout 5 "$__bin" -t -c "$__conf" >/dev/null 2>&1; then __valid="true"; else __valid="false"; fi
  fi
  if [ "$__json" = "1" ]; then
    printf '{"instance":"%s","conf":"%s","readable":true,"valid":%s,"servers":%s,"upstreams":%s}\n' \
      "$(nginx_json_escape "$NGTB_I_NAME")" "$(nginx_json_escape "$__conf")" "$__valid" "$__srv" "$__up"
  else
    printf 'instance: %s\n' "$NGTB_I_NAME"
    printf 'conf: %s\n' "$__conf"
    printf 'readable: true\n'
    printf 'valid: %s\n' "$__valid"
    printf 'servers: %s\n' "$__srv"
    printf 'upstreams: %s\n' "$__up"
  fi
  return 0
}

ngtb_cmd config "查看配置摘要与语法校验（只读）" "config [-i INSTANCE] [--json]" \
  --group "巡检与诊断" --risk low
