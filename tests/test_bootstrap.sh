#!/usr/bin/env bash
# 基础层：只 source bootstrap.sh 就能拿到领域 API 与注册表 API。
set -u
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/test_helper.sh"

out=$(bash -c 'set -eu; . "$1/lib/bootstrap.sh"; declare -F nginx_conf >/dev/null; declare -F ngtb_cmd >/dev/null; declare -F nginx_instance_file >/dev/null; printf ok' _ "$TEST_ROOT" 2>/dev/null)
assert_eq "ok" "$out" "bootstrap exposes nginx_* and ngtb_* APIs"

out=$(bash -c 'set -eu; . "$1/lib/bootstrap.sh"; nginx_conf NGTB_LOG_DIR "fallback"' _ "$TEST_ROOT" 2>/dev/null)
assert_eq "fallback" "$out" "nginx_conf falls back to default"
