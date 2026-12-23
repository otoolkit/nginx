#!/usr/bin/env bash
#
# ai 子命令 —— 给 AI agent 的机器接口。动作：guide（默认）| commands | recipes

cmd_ai() {
  local __action=""
  cli_opt_init
  cli_opts "$@" || return $?
  __action=${SK_OPTS_LEFT[0]:-guide}
  case "$__action" in
    guide) ai_guide || return $? ;;
    commands) ai_commands || return $? ;;
    recipes) ai_recipes || return $? ;;
    *)
      nginx_suggest_action "$__action" guide commands recipes
      return "$SK_USAGE"
      ;;
  esac
  return 0
}

ai_guide() {
  cat <<'EOF'
# NginxToolbox AI 使用指南

- 机器可读命令清单: nginxtoolbox ai commands
- 任务配方: nginxtoolbox ai recipes
- 完整离线参考: nginxtoolbox llms
- 优先只读命令；变更类命令必须显式 --apply/--yes 并经过确认。
- stdout 只输出数据；日志与进度在 stderr。
- --json 输出为单行合法 JSON；巡检命令退出码 1 表示有 FAIL 项。
- 退出码: 0 成功 / 1 一般错误或巡检 FAIL / 2 用法错 / 3 前置不满足 / 4 网络失败 / 5 校验失败。
EOF
  return 0
}

ai_commands() {
  local __i=0 __total=0
  __total=${#NGTB_REG_NAME[@]}
  printf '# name\tgroup\trisk\trequires\tusage\tdesc\n'
  while [ "$__i" -lt "$__total" ]; do
    printf '%s\t%s\t%s\t%s\t%s\t%s\n' \
      "${NGTB_REG_NAME[$__i]}" "${NGTB_REG_GROUP[$__i]}" \
      "${NGTB_REG_RISK[$__i]}" "${NGTB_REG_REQUIRES[$__i]}" \
      "${NGTB_REG_USAGE[$__i]}" "${NGTB_REG_DESC[$__i]}"
    __i=$((__i + 1))
  done
  return 0
}

ai_recipes() {
  cat <<'EOF'
# task	command	note
一屏概况	nginxtoolbox info	只读；输出当前实例与客户端信息
健康巡检	nginxtoolbox health all --json	退出码 1=有 FAIL 项；stdout 单行 JSON
注册实例	nginxtoolbox instance add prod-nginx --conf /etc/nginx/nginx.conf	文件写入 ~/.nginxtoolbox/instances
可用性探测	nginxtoolbox ping -i prod-nginx	优先探测 stub_status，否则执行 nginx -t
实例校验	nginxtoolbox instance validate prod-nginx	检查必填字段
离线速查	nginxtoolbox cheat show config	输出 nginx 配置检查与重载命令
配置摘要	nginxtoolbox config --json	只读；语法校验与 server/upstream 计数
vhost/upstream	nginxtoolbox vhosts --json / upstreams --json	解析生效配置（含 include）
运行时指标	nginxtoolbox status --json	读取 stub_status 指标
证书检查	nginxtoolbox certs --json	检查 ssl_certificate 主体与有效期
错误日志	nginxtoolbox logs -n 20 --json	级别计数与最近日志
生态联动	nginxtoolbox related --json	linux/prometheus/grafana/deps 联动
配置备份	nginxtoolbox backup create	配置目录打包 + manifest + sha256
备份校验	nginxtoolbox backup verify DIR	sha256 与 manifest 校验
配置恢复	nginxtoolbox restore DIR --apply --yes	默认演练；生产需 --confirm-production
配置审计	nginxtoolbox audit --json	server_tokens/autoindex/ssl_protocols
EOF
  return 0
}

ngtb_cmd ai "AI 机器接口（guide/commands/recipes）" "ai [guide|commands|recipes]" \
  --group "扩展与基础" --risk low
