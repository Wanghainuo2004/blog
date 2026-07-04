#!/bin/bash
# 用法: ./deploy.sh [password]
# 如果提供密码，则加密标记了 encrypted: true 的文章

set -e

PASSWORD=$1

echo "🔨 构建 Hugo 站点..."
hugo --minify --baseURL "https://Wanghainuo2004.github.io/blog/"

if [ -n "$PASSWORD" ]; then
  echo "🔒 加密标记了 encrypted: true 的文章..."

  # 检查 staticrypt 是否安装
  if ! command -v staticrypt &> /dev/null; then
    echo "❌ staticrypt 未安装，正在安装..."
    npm install -g staticrypt
  fi

  # 固定 salt 确保所有加密页面共享密码记忆
  SALT=$(echo -n 'blog-salt-2026' | shasum -a 256 | cut -d' ' -f1 | head -c 32)

  # 遍历所有 HTML 文件，检查是否包含加密标记
  ENCRYPTED_COUNT=0
  find public -name "*.html" -type f | while read -r file; do
    if grep -q 'data-encrypted="true"' "$file" 2>/dev/null; then
      echo "  加密: $file"
      staticrypt "$file" -p "$PASSWORD" --salt "$SALT" --remember 30 -o "$file"
      ENCRYPTED_COUNT=$((ENCRYPTED_COUNT + 1))
    fi
  done

  if [ $ENCRYPTED_COUNT -eq 0 ]; then
    echo "⚠️  未找到标记了 encrypted: true 的文章"
  else
    echo "✅ 加密完成，共加密 $ENCRYPTED_COUNT 篇文章"
  fi
else
  echo "ℹ️  未提供密码，跳过加密（所有文章公开访问）"
fi

echo "📤 推送到 GitHub..."
git add .
git commit -m "Deploy blog - $(date +%Y-%m-%d)"
git push origin main
echo "🎉 部署完成！"
