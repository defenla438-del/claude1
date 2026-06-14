#!/usr/bin/env bash
input=$(cat)
# node 输出两行: 第一行=显示文本, 第二行=剩余百分比(纯数字,无百分比则为空)
output=$(echo "$input" | node -e "
  let d='';
  process.stdin.on('data',c=>d+=c);
  process.stdin.on('end',()=>{
    try{
      const j=JSON.parse(d);
      const parts=[];
      const now=new Date();
      const time=now.toLocaleTimeString('zh-CN',{hour12:false});
      parts.push('🕐 '+time);
      if(j.workspace&&j.workspace.current_dir) parts.push('📁 '+j.workspace.current_dir);
      if(j.model&&j.model.display_name) parts.push('🤖 '+j.model.display_name);
      let pct=null;
      if(j.context_window&&j.context_window.remaining_percentage!=null){
        pct=j.context_window.remaining_percentage;
        let color,icon;
        if(pct>=75){ color='32'; icon='🟢'; }
        else if(pct>=35){ color='33'; icon='🟡'; }
        else if(pct>=20){ color='31'; icon='🔴'; }
        else{ color='35'; icon='⚠️'; }
        parts.push(icon+' Context: '+'\\033[1;'+color+'m'+pct+'%\\033[0m');
      }
      console.log(parts.join(' | '));
      console.log(pct!=null?pct:'');
    }catch(e){ console.log(''); console.log(''); }
  });
")
result=$(echo "$output" | sed -n '1p')
remaining=$(echo "$output" | sed -n '2p')

# 上下文告警: ≤30% 时通知桌宠
if [ -n "$remaining" ] && [ "$remaining" -le 30 ] 2>/dev/null; then
  echo "{\"remaining\":$remaining}" | bash "C:/Users/-沉/.claude/statusline-notify.sh" > /dev/null 2>&1 &
fi

echo -e "\033[36m$result\033[0m"