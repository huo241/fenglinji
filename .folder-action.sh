#!/bin/bash
# 文件夹操作脚本：文章保存到 src/content/blog 时由 Automator 调用
# 等待 Typora 写完文件，然后自动 commit + push

BLOG_DIR="/Users/Zhuanz/WorkBuddy/2026-09-21-21-19-52/fenglinji-blog/src/content/blog"
REPO="/Users/Zhuanz/WorkBuddy/2026-09-21-21-19-52/fenglinji-blog"
LOG="$REPO/.autopublish.log"

# 等 Typora 写完（连续 3 秒无变化）
last=""
for i in 1 2 3 4 5 6 7 8 9 10; do
  cur=$(stat -f '%N %m %z' "$BLOG_DIR"/*.md 2>/dev/null | sort | md5 -q)
  if [ "$cur" = "$last" ]; then
    break
  fi
  last="$cur"
  sleep 1
done

cd "$REPO" || exit 1

# 让 git 输出原始中文文件名（不转义成 \350\264 这种八进制）
git config core.quotepath false

# 暂停开关：存在 .autopublish-pause 时不发布（写草稿用）
if [ -f "$REPO/.autopublish-pause" ]; then
  echo "$(date '+%F %T') 暂停中（.autopublish-pause 存在），跳过" >> "$LOG"
  exit 0
fi

# 只处理文章相关改动（打开文件不产生改动，这里直接退出）
changed=$(git status --porcelain -- src/content/blog)
if [ -z "$changed" ]; then
  exit 0
fi

# 逐个检查改动文章：默认发布，只有标了 draft: true 的跳过
ready=""
while IFS= read -r line; do
  f=$(echo "$line" | awk '{print $NF}')
  [ -f "$f" ] || continue
  if grep -q '^draft: *true' "$f"; then
    echo "$(date '+%F %T') 跳过草稿: $f" >> "$LOG"
  else
    ready="$ready $f"
  fi
done <<< "$changed"

if [ -z "$ready" ]; then
  exit 0
fi

# 取文章标题作 commit message
msg=$(for f in $ready; do
  sed -n 's/^title: *//p' "$f" | head -1 | tr -d '"'
done | head -1)
[ -z "$msg" ] && msg="自动发布：$(date '+%Y-%m-%d %H:%M')"

# 只暂存标记为发布的文章，避免把草稿一起提交
for f in $ready; do git add "$f"; done
git commit -m "$msg" >> "$LOG" 2>&1

# 推送：代理优先，直连兜底
if ! git push origin main >> "$LOG" 2>&1; then
  echo "$(date '+%F %T') 代理推送失败，试直连" >> "$LOG"
  env -u HTTPS_PROXY -u HTTP_PROXY -u ALL_PROXY -u https_proxy -u http_proxy -u all_proxy \
    git push origin main >> "$LOG" 2>&1
fi

echo "$(date '+%F %T') 已发布: $msg" >> "$LOG"
