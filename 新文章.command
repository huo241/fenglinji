#!/bin/bash
# 风林集 · 新建文章（双击运行）
# 生成带 frontmatter 的 Markdown 模板，并用 Typora 打开

cd "$(dirname "$0")" || exit 1

echo "=== 风林集 · 新文章 ==="
printf "文章标题："
read -r title
if [ -z "$title" ]; then
  echo "标题不能为空"
  exit 1
fi

printf "分类（1=随笔 2=讲义，默认 1）："
read -r cat_choice
case "$cat_choice" in
  2) category="讲义" ;;
  *) category="随笔" ;;
esac

# slug 用日期+时间，避免中文文件名和重名
slug=$(date "+%Y%m%d-%H%M%S")
date_str=$(date "+%Y-%m-%d")
file="src/content/blog/post-$slug.md"

cat > "$file" <<EOF
---
title: "$title"
description: 
date: $date_str
category: $category
tags: []
pinned: false
---

EOF

echo "已创建：$file"
open -a Typora "$file"
echo "Typora 已打开。写完后双击「一键发布.command」即可上线。"
