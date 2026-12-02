#!/bin/bash
# 文件夹操作脚本：文章保存到 src/content/blog 时由 Automator 调用
# 等待 Typora 写完文件，然后自动 commit + push

BLOG_DIR="/Users/Zhuanz/WorkBuddy/2026-09-21-21-19-52/fenglinji-blog/src/content/blog"
REPO="/Users/Zhuanz/WorkBuddy/2026-09-21-21-19-52/fenglinji-blog"
LOG="$REPO/.autopublish.log"

# 等 Typora 写完（连续 3 秒无变化）
last=""
for i in 1 2 3 4 5 6 7 8 9 10; do
  cur=$(find "$BLOG_DIR" -maxdepth 1 -name '*.md' -exec stat -f '%N %m %z' {} \; | sort | md5 -q)
  if [ "$cur" = "$last" ]; then
    break
  fi
  last="$cur"
  sleep 1
done

cd "$REPO" || exit 1

# 只处理文章相关改动
if [ -z "$(git status --porcelain -- src/content/blog)" ]; then
  exit 0
fi

# 取文章标题作 commit message
msg=$(git status --porcelain -- src/content/blog | awk '{print $NF}' | while read -r f; do
  [ -f "$f" ] && sed -n 's/^title: *//p' "$f" | head -1 | tr -d '"'
done | head -1)
[ -z "$msg" ] && msg="自动发布：$(date '+%Y-%m-%d %H:%M')"

git add -A
git commit -m "$msg" >> "$LOG" 2>&1

# 推送：代理优先，直连兜底
if ! git push origin main >> "$LOG" 2>&1; then
  echo "$(date '+%F %T') 代理推送失败，试直连" >> "$LOG"
  env -u HTTPS_PROXY -u HTTP_PROXY -u ALL_PROXY -u https_proxy -u http_proxy -u all_proxy \
    git push origin main >> "$LOG" 2>&1
fi

echo "$(date '+%F %T') 已发布: $msg" >> "$LOG"
