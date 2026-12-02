#!/bin/bash
# 风林集 · 一键发布（双击运行）
# 自动 git add → commit → push，GitHub Actions 接管后续部署

cd "$(dirname "$0")" || exit 1

echo "=== 风林集 · 一键发布 ==="

# 检查是否有改动
if [ -z "$(git status --porcelain)" ]; then
  echo "没有需要发布的改动。"
  exit 0
fi

echo "改动清单："
git status --short
echo

# 提取本次改动里最新文章的标题作为 commit message
msg=$(git status --porcelain | awk '$2 ~ /\.md$/ {print $2}' | while read -r f; do
  [ -f "$f" ] && sed -n 's/^title: *//p' "$f" | head -1
done | head -1)
if [ -z "$msg" ]; then
  msg="更新：$(date '+%Y-%m-%d %H:%M')"
fi

git add -A
git commit -m "$msg"
if [ $? -ne 0 ]; then
  echo "提交失败。"
  exit 1
fi

echo "推送到 GitHub..."
# 代理不稳时直连兜底
if ! git push origin main 2>&1 | tail -5; then
  echo "代理推送失败，尝试直连..."
  env -u HTTPS_PROXY -u HTTP_PROXY -u ALL_PROXY -u https_proxy -u http_proxy -u all_proxy git push origin main 2>&1 | tail -5
fi

echo
echo "=== 完成 ==="
echo "GitHub Actions 会自动构建部署，约 1 分钟后上线。"
echo "查看进度：https://github.com/huo241/fenglinji/actions"
