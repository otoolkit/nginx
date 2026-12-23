# 这个工程：NginxToolbox

ShellKit 工程：库在 `vendor/shellkit/`，随工程走，不改全局环境。

## 结构

    bin/nginxtoolbox             入口：定位自身 -> 加载库与应用 -> 交互或 cli_run
    lib/bootstrap.sh       基础层入口（给别人引用的就是这层）
    lib/find_shellkit.sh   ShellKit 查找与加载（进程内只载一次）
    lib/nginx.sh        Nginx/OpenResty 领域 API（nginx_*）
    lib/registry.sh        命令元数据（ngtb_cmd）
    lib/app.sh             装配层：配置 + 加载 commands/*.sh + ext/ 发现
    lib/interactive.sh     交互前端（菜单 + REPL）
    commands/*.sh          子命令，末尾 ngtb_cmd 注册自己
    ext/                   扩展
    docs/llms.txt          离线 AI 参考（nginxtoolbox llms）
    tests/                 断言库 + 逐文件执行器
    vendor/shellkit/       ShellKit 1.15.0 副本（可剥离）

## 加一个子命令

新建 `commands/<cmd>.sh`，函数 `cmd_<cmd>`，文件末尾：

    ngtb_cmd <cmd> "描述" "<cmd> [选项]" --group "巡检与诊断" --requires "tool1" --risk low

然后 `make test`。命令名带短横会自动派发到下划线函数名。

## 硬约定

- stdout 只给数据；日志一律 `log_*`（stderr）。配置读写走 `conf_get_any` / `conf_set`。
- 出参用 `printf -v`；出参名不能撞保留名。
- 不直接改 `vendor/shellkit/`：升级库版本，而不是就地改。
- ShellKit 落点统一走 `load_shellkit`；同一进程只 source 一次 shellkit。
- 组合复用：`use_toolbox <NAME> [BASE]` 只 source 对方 `lib/bootstrap.sh`。
- 多 toolbox 同进程加载时，公开函数/环境变量必须带本仓库前缀：`nginx_*` / `NGTB_*`。
- 凭证不得进入命令行参数、日志、报告、AI 输出；实例配置只存凭证文件引用，不 `source`。
- Bash 3.2：禁 `declare -A` / `local -n` / `mapfile` / `${v^^}` / `[[ -v ]]`；
  空数组写 `${arr[@]+"${arr[@]}"}`；管道中不用 `head` / `grep -q`。
- 当前 v0.3.0：在 0.2.0 只读诊断基础上已实现配置备份/恢复（安全保护）与配置基线审计。

## 交付前自检

    bash -n 改过的脚本
    shellcheck -S warning -x bin/nginxtoolbox lib/*.sh commands/*.sh tests/*.sh
    make test
    ./bin/nginxtoolbox --help

退出码 0、没有 FAIL 行、自己看过输出。

## 退出码

0 成功；1 一般错误/巡检 FAIL；2 用法错；3 前置不满足；4 网络失败；5 校验失败。

## 当前范围

已实现：公共层、实例配置、info/ping/health、config（语法校验/配置解析）、vhosts、upstreams、status（stub_status）、certs、logs、related 生态联动、速查/AI/扩展/嵌入。

0.3.0 新增：backup create/list/verify、restore（演练/--apply --yes/生产 --confirm-production）、audit 安全基线审计。
