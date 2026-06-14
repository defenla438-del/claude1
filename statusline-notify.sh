#!/usr/bin/env bash
# 向 clawd-on-desk 桌宠发送上下文告警通知
# 用法: echo '{"remaining":25}' | bash statusline-notify.sh

FLAG_FILE="$HOME/.claude/.context-alert-triggered"

input=$(cat)
remaining=$(echo "$input" | node -e "
  let d='';
  process.stdin.on('data',c=>d+=c);
  process.stdin.on('end',()=>{
    try{ console.log(JSON.parse(d).remaining||0); }catch{ console.log(0); }
  });
")

# 读取或初始化上次记录的剩余百分比
last_file="$HOME/.claude/.context-alert-last"
last_pct=100
if [ -f "$last_file" ]; then
  last_pct=$(cat "$last_file" 2>/dev/null || echo 100)
fi
echo "$remaining" > "$last_file"

# 判断是否需要触发通知
# 条件1: 从 >30% 降到 ≤30%（首次跨越阈值）
# 条件2: 从 >20% 降到 ≤20%（二次提醒）
triggered=$(cat "$FLAG_FILE" 2>/dev/null || echo "0")

should_notify=0
if [ "$remaining" -le 20 ] && [ "$triggered" != "2" ]; then
  should_notify=1
  echo "2" > "$FLAG_FILE"
elif [ "$remaining" -le 30 ] && [ "$triggered" = "0" ]; then
  should_notify=1
  echo "1" > "$FLAG_FILE"
fi

# 如果剩余量回升到 >30%，重置标记
if [ "$remaining" -gt 30 ]; then
  echo "0" > "$FLAG_FILE"
fi

if [ "$should_notify" = "0" ]; then
  exit 0
fi

# 读取 clawd-on-desk 端口
runtime_file="$HOME/.clawd/runtime.json"
port=23333
if [ -f "$runtime_file" ]; then
  p=$(node -e "
    try{
      const j=JSON.parse(require('fs').readFileSync('$runtime_file','utf8'));
      if(j.port>=23333&&j.port<=23337) console.log(j.port);
      else console.log(23333);
    }catch{ console.log(23333); }
  ")
  port=$p
fi

# 构造通知消息
if [ "$remaining" -le 20 ]; then
  msg="⚠️ 上下文仅剩 ${remaining}%！建议立即压缩。"
else
  msg="🟡 上下文剩余 ${remaining}%，接近上限。是否需要压缩？"
fi

# 发送 POST 到 /state
curl -s -m 2 -X POST "http://127.0.0.1:${port}/state" \
  -H "Content-Type: application/json" \
  -d "{\"state\":\"notification\",\"event\":\"Notification\",\"session_id\":\"statusline-alert\",\"agent_id\":\"claude-code\"}" \
  > /dev/null 2>&1 &

# 同时输出到 statusLine（让消息在状态栏也可见）
echo "$msg"
