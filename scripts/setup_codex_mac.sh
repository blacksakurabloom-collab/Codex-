#!/usr/bin/env bash
# 一键检查 / 安装 Codex CLI，配置 Claude Code 免确认调用 `codex exec`，并试跑一个小任务。
# 用法：bash scripts/setup_codex_mac.sh            （全部步骤）
#       bash scripts/setup_codex_mac.sh --no-test  （跳过试跑）
# 兼容 macOS 自带的 bash 3.2，也可在 Linux 上运行。
set -euo pipefail

RUN_TEST=1
[ "${1:-}" = "--no-test" ] && RUN_TEST=0

ok()   { printf '\033[32m✔\033[0m %s\n' "$*"; }
info() { printf '\033[36m➜\033[0m %s\n' "$*"; }
warn() { printf '\033[33m!\033[0m %s\n' "$*"; }
die()  { printf '\033[31m✘\033[0m %s\n' "$*" >&2; exit 1; }

# ---------------------------------------------------------------- 1. 检查 / 安装
info "1/4 检查 Codex CLI"
if command -v codex >/dev/null 2>&1; then
  ok "已安装：$(command -v codex)  ($(codex --version 2>/dev/null || echo '版本未知'))"
else
  warn "未找到 codex，开始安装"
  if command -v npm >/dev/null 2>&1; then
    if ! npm i -g @openai/codex; then
      die "npm 全局安装失败（多半是权限问题）。可改用：sudo npm i -g @openai/codex，或 brew install --cask codex"
    fi
  elif command -v brew >/dev/null 2>&1; then
    brew install --cask codex
  else
    die "既没有 npm 也没有 Homebrew。请先安装 Node.js（https://nodejs.org）或 Homebrew（https://brew.sh），再重新运行本脚本"
  fi
  hash -r
  command -v codex >/dev/null 2>&1 || die "安装后仍找不到 codex，请检查 PATH（npm prefix -g 下的 bin 目录）"
  ok "安装完成：$(codex --version 2>/dev/null)"
fi

# ---------------------------------------------------------------- 2. 登录
info "2/4 检查登录状态"
if codex login status >/dev/null 2>&1; then
  ok "已登录（$(codex login status 2>&1 | head -1)）"
else
  if [ -t 0 ]; then
    warn "尚未登录，即将打开 ChatGPT 登录（使用 API Key 可按 Ctrl+C 后执行：printenv OPENAI_API_KEY | codex login --with-api-key）"
    codex login
    codex login status >/dev/null 2>&1 || die "登录未完成"
    ok "登录成功"
  else
    die "尚未登录，且当前不是交互终端。请在终端运行 codex login 后重试"
  fi
fi

# ---------------------------------------------------------------- 3. 配置 Claude Code
info "3/4 配置 Claude Code 权限（~/.claude/settings.json）"
SETTINGS="$HOME/.claude/settings.json"
mkdir -p "$HOME/.claude"
if [ -f "$SETTINGS" ]; then
  cp "$SETTINGS" "$SETTINGS.bak.$(date +%Y%m%d%H%M%S)"
fi

MERGE_PY='
import json, os, sys
p = sys.argv[1]
d = {}
if os.path.exists(p) and os.path.getsize(p) > 0:
    with open(p) as f:
        d = json.load(f)
perms = d.setdefault("permissions", {})
allow = perms.setdefault("allow", [])
for rule in ["Bash(codex exec:*)", "Bash(codex --version)", "Bash(codex login status)"]:
    if rule not in allow:
        allow.append(rule)
with open(p, "w") as f:
    json.dump(d, f, indent=2, ensure_ascii=False)
    f.write("\n")
'
MERGE_JS='
const fs = require("fs"); const p = process.argv[1];
let d = {}; if (fs.existsSync(p) && fs.statSync(p).size > 0) d = JSON.parse(fs.readFileSync(p, "utf8"));
d.permissions = d.permissions || {}; const a = d.permissions.allow = d.permissions.allow || [];
for (const r of ["Bash(codex exec:*)", "Bash(codex --version)", "Bash(codex login status)"]) if (!a.includes(r)) a.push(r);
fs.writeFileSync(p, JSON.stringify(d, null, 2) + "\n");
'
# macOS 未装命令行工具时 /usr/bin/python3 只是个占位程序，所以先试跑一下
if python3 -c 'import json' >/dev/null 2>&1; then
  python3 -c "$MERGE_PY" "$SETTINGS"
elif command -v node >/dev/null 2>&1; then
  node -e "$MERGE_JS" "$SETTINGS"
else
  die "需要 python3 或 node 来修改 $SETTINGS；也可以手动把 \"Bash(codex exec:*)\" 加进 permissions.allow"
fi
ok "已允许 Claude Code 直接运行 codex exec（原文件已备份为 settings.json.bak.*）"

# ---------------------------------------------------------------- 4. 试跑
if [ "$RUN_TEST" = 1 ]; then
  info "4/4 试跑：让 Codex 创建并运行 hello.py"
  TRY_DIR="$(mktemp -d "${TMPDIR:-/tmp}/codex-try.XXXXXX")"
  ( cd "$TRY_DIR" && codex exec --skip-git-repo-check --sandbox workspace-write \
      "在当前目录创建 hello.py，内容是打印 Hello from Codex，然后运行它" ) || die "codex exec 运行失败，请看上面的输出"
  if [ -f "$TRY_DIR/hello.py" ] && python3 "$TRY_DIR/hello.py" 2>/dev/null | grep -q "Hello from Codex"; then
    ok "试跑成功：$TRY_DIR/hello.py 输出 Hello from Codex"
  else
    warn "Codex 跑完了，但没有找到预期的 hello.py 输出，请检查 $TRY_DIR"
    exit 1
  fi
else
  info "4/4 已跳过试跑"
fi

echo
ok "全部完成。在 Claude Code 会话里可以直接说：用 codex exec 帮我做 XXX"
