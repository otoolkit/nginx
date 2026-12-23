#!/usr/bin/env bash
#
# bootstrap.sh —— NginxToolbox 基础层入口（给别人引用的唯一入口）。
# 只装配能力，不装配界面；公开 API（nginx_* / ngtb_*）破坏性改动会升 NGTB_API_VERSION。

__ngtb_self=${BASH_SOURCE[0]}
while [ -L "$__ngtb_self" ]; do
  __ngtb_linkdir=$(cd -P "$(dirname "$__ngtb_self")" &>/dev/null && pwd)
  __ngtb_self=$(readlink "$__ngtb_self")
  case "$__ngtb_self" in
    /*) ;;
    *) __ngtb_self="$__ngtb_linkdir/$__ngtb_self" ;;
  esac
done
NGTB_ROOT="$(cd -P "$(dirname "$__ngtb_self")/.." &>/dev/null && pwd)"
export NGTB_ROOT
unset __ngtb_self __ngtb_linkdir

NGTB_HOME="${NGTB_HOME:-$NGTB_ROOT}"
export NGTB_HOME

NGTB_API_VERSION=1
export NGTB_API_VERSION

. "$NGTB_ROOT/lib/find_shellkit.sh"
if ! load_shellkit "$NGTB_ROOT" "$NGTB_HOME"; then
  return 3 2>/dev/null || exit 3
fi

. "$NGTB_ROOT/lib/nginx.sh"
. "$NGTB_ROOT/lib/nginx_query.sh"
. "$NGTB_ROOT/lib/registry.sh"

if ! declare -F _t >/dev/null 2>&1; then
  _t() { printf '%s' "${1:-}"; }
fi
