#!/bin/bash
# 风林集自动发布 —— 双击启动一次，之后常驻后台
# 关闭这个窗口 = 停止自动发布；平时最小化即可

REPO="/Users/Zhuanz/WorkBuddy/2026-09-21-21-19-52/fenglinji-blog"
LOG="$REPO/.autopublish.log"

echo "=========================================="
echo "  风林集自动发布 已启动"
echo "=========================================="
echo ""
echo "  现在去 Typora 写文章吧，Cmd+S 保存后"
echo "  20 秒内自动提交推送上线。"
echo ""
echo "  · 这个窗口最小化即可，不要关闭"
echo "  · 关闭窗口 = 停止自动发布"
echo "  · 按 Ctrl+C 也可以停止"
echo "  · 日志：$LOG"
echo ""
echo "=========================================="

while true; do
  bash "$REPO/.folder-action.sh"
  sleep 20
done
