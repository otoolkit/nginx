#!/usr/bin/env bash
#
# related 子命令：OToolkit 生态联动提示（只读）。

cmd_related() {
  local __json=0 __first=1
  cli_opt_init
  cli_opt __json --json
  cli_opts "$@" || return $?
  if [ "$__json" = "1" ]; then
    printf '{"toolbox":"nginxtoolbox","related":['
  else
    printf '相关工具箱（OToolkit 生态）：\n'
  fi
  _ngtb_rel() {
    local __name=${1:-} __cli=${2:-} __desc=${3:-} __url=${4:-} __installed=false
    if [ -n "$__cli" ]; then
      if os_has_cmd "$__cli"; then __installed=true; fi
    else
      if [ -n "${OTOOLKIT_DEPS_DIR:-}" ] && [ -d "${OTOOLKIT_DEPS_DIR}/bin" ]; then __installed=true
      elif [ -d "${HOME}/.local/share/otoolkit-deps" ]; then __installed=true
      fi
    fi
    if [ "$__json" = "1" ]; then
      if [ "$__first" = "1" ]; then __first=0; else printf ','; fi
      printf '{"name":"%s","cli":"%s","installed":%s,"description":"%s","url":"%s"}' \
        "$(nginx_json_escape "$__name")" "$(nginx_json_escape "$__cli")" "$__installed" "$(nginx_json_escape "$__desc")" "$(nginx_json_escape "$__url")"
    else
      if [ "$__installed" = "true" ]; then
        printf '  [已安装] %s (%s) — %s\n' "$__name" "$__cli" "$__desc"
      else
        printf '  [未安装] %s (%s) — %s\n' "$__name" "$__cli" "$__desc"
      fi
      printf '            %s\n' "$__url"
    fi
  }
  _ngtb_rel linux linuxtoolbox "宿主机系统/磁盘/网络巡检" "https://github.com/otoolkit/linux"
  _ngtb_rel deps "" "离线依赖包（nginx 可选组件、jq/curl 等）" "https://github.com/otoolkit/deps/releases/tag/v0.1.0"
  _ngtb_rel prometheus prometheustoolbox "采集 stub_status 指标与告警" "https://github.com/otoolkit/prometheus"
  _ngtb_rel grafana grafanatoolbox "Nginx 指标看板与告警展示" "https://github.com/otoolkit/grafana"
  if [ "$__json" = "1" ]; then printf ']}\n'; fi
  return 0
}

ngtb_cmd related "OToolkit 生态相关工具箱与联动提示" "related [--json]" \
  --group "巡检与诊断" --risk low
