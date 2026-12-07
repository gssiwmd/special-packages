#!/bin/bash
## 拉取或者更新相关插件
# 定义克隆函数1
function git_clone() {
  git clone --depth 1 "$1" "$2" || true
}

# 定义克隆函数2
function git_sparse_clone() {
  branch="$1" rurl="$2" localdir="$3" && shift 3
  git clone -b "$branch" --depth 1 --filter=blob:none --sparse "$rurl" "$localdir"
  cd "$localdir"
  git sparse-checkout init --cone
  git sparse-checkout set "$@"
  mv -n "$@" ../
  cd ..
  rm -rf "$localdir"
}

# 定义移动函数
function mvdir() {
  find "$1"/* -maxdepth 0 -type d -exec mv -n {} ./ \;
  rm -rf "$1"
}

# 定义快捷拷贝函数
function cpdir() {
  find "$1"/* -maxdepth 0 -type d -exec cp -rf {} ./ \;
  rm -rf "$1"
}

# 用 rebase 拉取，避免远程有新提交时产生 merge commit 或非快进失败
git pull --rebase --autostash || true

# 1. 安全清理：保留 .git、.github 及白名单文件/目录
# 用 find 替代 ls|grep|xargs，避免文件名含空格或特殊字符时出错
find . -mindepth 1 -maxdepth 1 \
  ! -name '.git' ! -name '.github' \
  ! -name 'iptv' ! -name 'README.md' ! -name 'update.sh' ! -name '_config.yml' \
  -exec rm -rf {} +

# --- 开始下载代理插件 ---

# 1. Passwall & Packages
git clone --depth 1 https://github.com/Openwrt-Passwall/openwrt-passwall && cpdir openwrt-passwall
git clone --depth 1 https://github.com/Openwrt-Passwall/openwrt-passwall-packages && cpdir openwrt-passwall-packages

# 2. momo
git clone --depth 1 https://github.com/nikkinikki-org/OpenWrt-momo OpenWrt-momo \
  && find OpenWrt-momo -maxdepth 1 -name '*momo*' -exec mv -n {} ./ \; \
  ; rm -rf OpenWrt-momo

# 3. homeproxy
git clone -b master --depth 1 https://github.com/immortalwrt/homeproxy luci-app-homeproxy \
  && rm -rf ./luci-app-homeproxy/.git ./luci-app-homeproxy/.github

# 4. OpenClash
git clone -b master --depth 1 https://github.com/vernesong/OpenClash \
  && mv -n OpenClash/luci-app-openclash ./ \
  ; rm -rf OpenClash

# ddnsto
git clone --depth 1 https://github.com/linkease/nas-packages.git \
  && cp -rf ./nas-packages/network/services/ddnsto . \
  ; rm -rf ./nas-packages
git clone --depth 1 https://github.com/linkease/nas-packages-luci.git \
  && cp -rf ./nas-packages-luci/luci/luci-app-ddnsto . \
  ; rm -rf ./nas-packages-luci

# luci-app-openlist2
git clone --depth 1 https://github.com/sbwml/luci-app-openlist2 oplist && cpdir oplist

# luci-app-mosdns
git clone --depth 1 https://github.com/sbwml/luci-app-mosdns openwrt-mos && mv -n openwrt-mos/{*mosdns,geo2txt} ./; rm -rf openwrt-mos

# Argon Theme (清理其自带的 git/github 记录)
git clone --depth 1 https://github.com/jerrykuku/luci-theme-argon.git \
  && rm -rf ./luci-theme-argon/.git ./luci-theme-argon/.github
# git clone --depth 1 https://github.com/jerrykuku/luci-app-argon-config.git && rm -rf ./luci-app-argon-config/.git ./luci-app-argon-config/.github

# --- 特殊提取：ZeroTier (使用 tar 方式直接提取特定目录) ---

# 提取 luci-app-zerotier (界面)
# --strip-components=2 跳过压缩包内的 'luci-master/applications/' 路径层级
curl -L https://github.com/immortalwrt/luci/archive/refs/heads/master.tar.gz \
  | tar -xz --strip-components=2 --wildcards "*/applications/luci-app-zerotier/"
sed -i 's|../../luci.mk|$(TOPDIR)/feeds/luci/luci.mk|g' ./luci-app-zerotier/Makefile

# 提取 zerotier (核心程序)
# 压缩包内路径是: packages-master/net/zerotier/
curl -L https://github.com/immortalwrt/packages/archive/refs/heads/master.tar.gz \
  | tar -xz --strip-components=2 --wildcards "*/net/zerotier/"

# sing-box 1.15 把 independent_cache / store_rdrc 从警告升级为 FATAL，
# momo 默认值仍开启会导致内核启动失败
sed -i -e "s/option 'dns_independent_cache' '1'/option 'dns_independent_cache' '0'/" \
       -e "s/option 'cache_store_rdrc' '1'/option 'cache_store_rdrc' '0'/" momo/files/momo.conf

# 4. 提交并推送
git add -A
if ! git diff --cached --quiet; then
  git commit -m "Auto Update: $(date '+%Y-%m-%d %H:%M:%S')"
  git push
else
  echo "No changes detected, skipping push."
fi
