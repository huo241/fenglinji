#!/bin/bash
# 风林集自动发布 —— 一键安装（在你自己的终端里运行）
# 用法：bash /Users/Zhuanz/WorkBuddy/2026-09-21-21-19-52/fenglinji-blog/setup-autopublish.sh

REPO="/Users/Zhuanz/WorkBuddy/2026-09-21-21-19-52/fenglinji-blog"
LABEL="com.fenglinji.autopublish"
PLIST="$HOME/Library/LaunchAgents/$LABEL.plist"

echo "== 风林集自动发布安装 =="

# 1. 卸载旧的同名服务（如果存在）
launchctl bootout "gui/$(id -u)/$LABEL" 2>/dev/null
rm -f "$PLIST"

# 2. 写 plist：每 20 秒检查一次文章目录
cat > "$PLIST" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>Label</key><string>$LABEL</string>
  <key>ProgramArguments</key>
  <array>
    <string>/bin/bash</string>
    <string>$REPO/.folder-action.sh</string>
  </array>
  <key>StartInterval</key><integer>20</integer>
  <key>RunAtLoad</key><true/>
  <key>StandardOutPath</key><string>$REPO/.autopublish-stdout.log</string>
  <key>StandardErrorPath</key><string>$REPO/.autopublish-stderr.log</string>
</dict>
</plist>
EOF

# 3. 加载服务
launchctl bootstrap "gui/$(id -u)" "$PLIST" 2>&1 || {
  echo "加载失败，尝试旧语法..."
  launchctl load "$PLIST" 2>&1
}

echo ""
echo "== 状态 =="
launchctl list | grep fenglinji || echo "（服务未列出，可能未加载成功）"
echo ""
echo "安装完成。Typora 里 Cmd+S 保存文章后，20 秒内自动提交推送。"
echo "日志：$REPO/.autopublish.log"
echo ""
echo "暂停发布：在 $REPO 建一个空文件 .autopublish-pause"
echo "彻底卸载：bash $REPO/uninstall-autopublish.sh"
