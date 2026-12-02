#!/bin/bash
# 卸载风林集自动发布服务
LABEL="com.fenglinji.autopublish"
launchctl bootout "gui/$(id -u)/$LABEL" 2>/dev/null
rm -f "$HOME/Library/LaunchAgents/$LABEL.plist"
echo "已卸载自动发布服务。"
