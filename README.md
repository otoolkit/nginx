# NginxToolbox

[![OToolkit 官网](https://img.shields.io/badge/🌐-OToolkit%20官网-0d7a5f)](https://otoolkit.github.io/)

离线可用、可交互、可扩展的 Nginx / OpenResty 运维工具箱，覆盖配置、运行时、证书、日志与上游诊断。

> 当前版本 **0.3.0**：在 0.2.0 只读诊断基础上新增配置备份/恢复（默认演练与生产确认）及配置安全基线审计。

> 统一官网：[OToolkit 工具箱矩阵](https://otoolkit.github.io/toolboxes/) · 人工使用：[离线使用指南](https://otoolkit.github.io/usage/) · 可选 AI：[AI 使用指南](https://otoolkit.github.io/ai-guide/) / [llms.txt](https://otoolkit.github.io/llms.txt) · 所属组织：[OToolkit](https://github.com/otoolkit)

> 离线、无 AI 也能完整使用：直接运行 `nginxtoolbox` 进入交互菜单，`nginxtoolbox --help` / `doctor` / `cheat` 均随包提供。

## 快速开始

    ./bin/nginxtoolbox --help
    ./bin/nginxtoolbox version
    ./bin/nginxtoolbox doctor
    ./bin/nginxtoolbox llms

    ./bin/nginxtoolbox instance add demo --conf /etc/nginx/nginx.conf
    ./bin/nginxtoolbox instance use demo
    ./bin/nginxtoolbox instance validate demo
    ./bin/nginxtoolbox info
    ./bin/nginxtoolbox ping

    ./bin/nginxtoolbox config --json
    ./bin/nginxtoolbox vhosts --json
    ./bin/nginxtoolbox upstreams --json
    ./bin/nginxtoolbox status --json
    ./bin/nginxtoolbox certs --json
    ./bin/nginxtoolbox logs -n 20 --json
    ./bin/nginxtoolbox related --json

    ./bin/nginxtoolbox backup create
    ./bin/nginxtoolbox backup list
    ./bin/nginxtoolbox backup verify DIR
    ./bin/nginxtoolbox restore DIR               # 默认演练
    ./bin/nginxtoolbox restore DIR --apply --yes
    ./bin/nginxtoolbox audit --json

## 命令

| 命令 | 说明 |
|---|---|
| `version` | 打印工具箱、API 与 ShellKit 版本 |
| `doctor` | 运行环境与工具链自检 |
| `llms` | 打印离线 AI 参考（docs/llms.txt） |
| `ai [guide\|commands\|recipes]` | AI Agent 机器接口 |
| `cheat [list\|show TOPIC]` | 离线命令速查 |
| `instance` | 实例配置管理（list/path/show/add/use/current/remove/validate） |
| `info [-i NAME]` | 工具箱与实例概况（只读） |
| `ping [-i NAME]` | 实例连通性/可用性探测 |
| `health [scope] [--json]` | 基础健康巡检（退出码 1 表示有 FAIL） |
| `config [-i NAME] [--json]` | 配置摘要与 `nginx -t` 语法校验（只读） |
| `vhosts [-i NAME] [--json]` | 解析 server 块：listen/server_name/root/证书（只读） |
| `upstreams [-i NAME] [--json]` | 解析 upstream 块与后端 server（只读） |
| `status [-i NAME] [--json]` | 读取 stub_status 运行时指标 |
| `certs [-i NAME] [--json]` | 检查 ssl_certificate 证书主体与有效期 |
| `logs [PATH] [-n N] [--json]` | 汇总错误日志级别并输出最近日志 |
| `related [--json]` | OToolkit 生态相关工具箱与联动提示 |
| `backup [create\|list\|verify DIR]` | 配置备份（tar.gz + manifest.json + sha256） |
| `restore DIR [--apply --yes]` | 配置恢复演练/落盘（生产实例需 --confirm-production NAME） |
| `audit [--json]` | 配置安全基线审计（server_tokens/autoindex/ssl_protocols） |
| `extend` | 扩展管理（list/path/new/doc） |
| `embed` | 嵌出基础库到其他工程（to DIR / api） |
| `api` | 打印公开 API |

## 安全约定

- 新命令均为只读查询：`config` 只做语法校验，`status` 只 GET stub_status URL，不执行 reload/重启。
- `logs` 输出默认截断 240 字符；`vhosts`/`upstreams` 只解析配置文本，不修改配置。
- 外部工具查找顺序：`$OTOOLKIT_DEPS_DIR/bin` → `<home>/deps/bin` → `NGTB_DEPS_DIR/bin` → `PATH`。
- 未配置 `NGTB_STATUS_URL` 时 `status` 返回退出码 3（前置不满足），不伪装成功。
- `backup` 备份实例配置目录并生成 manifest + sha256；`restore` 默认演练，落盘需 `--apply --yes`，生产实例（NGTB_ENV=production/prod/online）还需 `--confirm-production NAME`，恢复前会检查归档路径并保留当前配置安全副本。

## 与 OToolkit 生态联动

- 离线依赖：`otoolkit/deps` v0.1.0 提供可选 `nginx` 与 `jq`/`curl` 等基础工具；设置 `OTOOLKIT_DEPS_DIR` 后可被本工具箱优先发现。
- 相关工具箱：`linux`（宿主机巡检）、`prometheus`（采集 stub_status 指标）、`grafana`（Nginx 看板）；运行 `nginxtoolbox related --json` 查看安装状态。
- 跨项目文档：[工具箱矩阵](https://otoolkit.github.io/toolboxes/) · [离线使用指南](https://otoolkit.github.io/usage/) · [AI 指南](https://otoolkit.github.io/ai-guide/)。

## 典型使用场景

1. 配置体检：`config --json` 看语法校验与 server/upstream 数量，再 `vhosts`/`upstreams` 看明细。
2. 运行观测：`status --json` 查看 active/accepts/requests，`certs` 检查证书是否过期，`logs -n 50` 定位错误。
3. 变更保护：`backup create` 备份当前配置，`audit --json` 检查安全基线（server_tokens/autoindex/ssl_protocols），`restore DIR --apply --yes` 可回滚。
4. 生态联动：`related --json` 输出建议配合的 `linux`/`prometheus`/`grafana`/`deps` 及安装状态。

## 实例配置

实例配置保存在 `~/.nginxtoolbox/instances/<name>.conf`，只使用 `KEY=VALUE`，不 `source`。
示例：

    NGTB_FLAVOR=auto
    NGTB_ENV=production
    NGTB_PREFIX=/usr/local/openresty/nginx
    NGTB_CONF=/usr/local/openresty/nginx/conf/nginx.conf
    NGTB_PID_FILE=/usr/local/openresty/nginx/logs/nginx.pid
    NGTB_STATUS_URL=http://127.0.0.1/nginx_status
    NGTB_DEPLOYMENT=systemd
    NGTB_SERVICE=openresty

配置文件只保存凭证文件引用，不在命令行传明文口令。

## 工程结构

    bin/nginxtoolbox             入口
    lib/bootstrap.sh       基础层入口（embed / use_toolbox 引用这一层）
    lib/nginx.sh        领域 API（nginx_*）
    lib/nginx_query.sh  领域查询辅助层（实例装载/配置展开/工具查找）
    lib/registry.sh        命令元数据（ngtb_cmd）
    lib/app.sh             应用装配层
    lib/interactive.sh     交互菜单 + REPL
    commands/*.sh          子命令（文件末尾 ngtb_cmd 注册）
    ext/                   扩展
    docs/llms.txt          离线 AI 参考
    tests/                 测试
    vendor/shellkit/       ShellKit 1.15.0 副本

## 命名约定

- 仓库 / CLI: `nginxtoolbox`
- 产品名: `NginxToolbox`
- 工程变量前缀: `NGTB_*`；命令注册: `ngtb_cmd`；领域 API: `nginx_*`
- 数据目录: `~/.nginxtoolbox/`；日志: `~/.local/share/nginxtoolbox/logs`

## 开发

    make test        # 全部测试
    make lint        # shellcheck（装了才跑）
    make fmt         # shfmt 只检查不改
    make version     # 打印版本
    make completion  # 输出 bash 补全脚本

贡献前请先读 `AGENTS.md`。
