# NginxToolbox

[![OToolkit 官网](https://img.shields.io/badge/🌐-OToolkit%20官网-0d7a5f)](https://otoolkit.github.io/)

离线可用、可交互、可扩展的 Nginx / OpenResty 运维工具箱，覆盖配置、运行时、证书、日志与上游诊断。

> 当前版本 **0.1.0（骨架）**：公共工程骨架、实例配置、基础巡检/探测、扩展与嵌入接口已就绪。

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
| `extend` | 扩展管理（list/path/new/doc） |
| `embed` | 嵌出基础库到其他工程（to DIR / api） |
| `api` | 打印公开 API |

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
