#!/usr/bin/env bash
# UserPromptSubmit hook: 检查上下文告警标记，低上下文时输出提示
# Claude 会在对话中看到这段提示，从而主动询问用户是否压缩

FLAG_FILE="$HOME/.claude/.context-alert-triggered"
triggered=$(cat "$FLAG_FILE" 2>/dev/null || echo "0")

if [ "$triggered" = "1" ]; then
  echo "[系统提示] 当前会话上下文使用量已超过 70%（剩余不足 30%）。请主动询问用户是否需要压缩上下文（使用 compact 命令）。"
elif [ "$triggered" = "2" ]; then
  echo "[系统提示] 当前会话上下文使用量已超过 80%（剩余不足 20%），情况紧急。请立即询问用户是否需要压缩上下文（使用 compact 命令）。"
fi
