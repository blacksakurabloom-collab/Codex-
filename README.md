# Codex-

在 Mac 上一键装好 **Codex CLI**，并配置 **Claude Code** 能在终端里直接调用 Codex 来执行任务。

## 一键配置

```bash
git clone https://github.com/blacksakurabloom-collab/Codex-.git
cd Codex-
bash scripts/setup_codex_mac.sh
```

脚本依次做四件事，每一步都会打印结果：

| 步骤 | 内容 |
| --- | --- |
| 1. 检查 / 安装 | 已安装就显示版本；没装就用 `npm i -g @openai/codex` 安装，没有 npm 时改用 `brew install --cask codex` |
| 2. 登录 | 用 `codex login status` 检查；没登录就打开 ChatGPT 登录页（需要你在浏览器里点完） |
| 3. 配置 Claude Code | 在 `~/.claude/settings.json` 的 `permissions.allow` 里加入 `Bash(codex exec:*)` 等规则，原文件先备份为 `settings.json.bak.<时间>`；重复运行不会加重复条目 |
| 4. 试跑 | 在临时目录里让 Codex 创建并运行 `hello.py`，输出 `Hello from Codex` 即算成功 |

看到最后一行「全部完成」就配好了。跳过试跑：`bash scripts/setup_codex_mac.sh --no-test`。

## 在 Claude Code 里使用

配置完成后，新开一个 Claude Code 会话，直接说：

> 用 codex exec 帮我给这个项目补上单元测试

Claude Code 会在终端里运行类似下面的命令，不再弹出确认：

```bash
codex exec --sandbox workspace-write -C <项目目录> "<任务描述>"
```

常用参数（Codex CLI 0.179.0）：

- `-s, --sandbox read-only | workspace-write | danger-full-access`：Codex 能改动的范围，一般用 `workspace-write`
- `-C <目录>`：指定工作目录
- `--skip-git-repo-check`：允许在非 git 目录里运行
- `--json`：输出 JSON 事件流，方便程序解析

想让某个项目里的 Claude 主动用 Codex，可以在该项目的 `CLAUDE.md` 里写一句：

```markdown
需要第二意见或委派独立子任务时，用 `codex exec --sandbox workspace-write -C <目录> "<任务>"` 调用 Codex。
```

## 常见问题

- **npm 报 EACCES 权限错误**：改用 `sudo npm i -g @openai/codex` 或 `brew install --cask codex`，再重新运行脚本。
- **装好后提示找不到 codex**：新开一个终端窗口（让 PATH 生效）再运行。
- **用 API Key 而不是 ChatGPT 账号**：`printenv OPENAI_API_KEY | codex login --with-api-key`，然后重新运行脚本。
- **没有 python3 也没有 node**：脚本无法自动改 `settings.json`，手动把 `"Bash(codex exec:*)"` 加进 `permissions.allow` 即可。

## 环境要求

- macOS（自带 bash 3.2 即可），Linux 同样可用
- Node.js 18+ 或 Homebrew（用于安装 Codex）
- python3 或 node（用于修改 Claude Code 配置）
