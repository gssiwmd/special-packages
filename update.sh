#!/bin/bash
         
         # 定义克隆函数1
         function git_clone() {
          git clone --depth 1 $1 $2 || true
         }
         
         # 定义克隆函数2
         function git_sparse_clone() {
          branch="$1" rurl="$2" localdir="$3" && shift 3
          git clone -b $branch --depth 1 --filter=blob:none --sparse $rurl $localdir
          cd $localdir
          git sparse-checkout init --cone
          git sparse-checkout set $@
          mv -n $@ ../
          cd ..
          rm -rf $localdir
         }

         #定义移动函数
         function mvdir() {
          mv -n `find $1/* -maxdepth 0 -type d` ./
          rm -rf $1
         }

         # 定义快捷拷贝函数
         function cpdir() {
          cp -rf `find $1/* -maxdepth 0 -type d` ./
          rm -rf $1
         }

          
          git pull
          # 1. 安全清理：排除掉 .git, .github 以及你的保留文件/目录
          # 使用 ls -A 配合 grep 是为了防止 find 命令在某些环境下误触隐藏的 .github 文件夹
          ls -A | grep -vE '\.git|\.github|iptv|README.md|update.sh|_config.yml' | xargs rm -rf 

          # --- 开始下载代理插件 ---
          #1.Passwall & Packages
          # git clone --depth 1 https://github.com/Openwrt-Passwall/openwrt-passwall && cpdir openwrt-passwall
          # git clone --depth 1 https://github.com/Openwrt-Passwall/openwrt-passwall-packages && cpdir openwrt-passwall-packages
          #2.momo
          git clone --depth 1 https://github.com/nikkinikki-org/OpenWrt-momo OpenWrt-momo && mv -n OpenWrt-momo/*momo ./ ; rm -rf OpenWrt-momo
          #3.homeproxy
          git clone -b master --depth 1  https://github.com/immortalwrt/homeproxy luci-app-homeproxy && rm -rf ./luci-app-homeproxy/.git ./luci-app-homeproxy/.github
          #4. OpenClash
          git clone -b master --depth 1 https://github.com/vernesong/OpenClash && mv -n OpenClash/luci-app-openclash ./; rm -rf OpenClash
         
          # ddnsto
          git clone --depth 1 https://github.com/linkease/nas-packages.git && cp -rf ./nas-packages/network/services/ddnsto . ; rm -rf ./nas-packages
          git clone --depth 1 https://github.com/linkease/nas-packages-luci.git && cp -rf ./nas-packages-luci/luci/luci-app-ddnsto . ; rm -rf ./nas-packages-luci

          # luci-app-openlist2
          git clone --depth 1 https://github.com/sbwml/luci-app-openlist2 oplist && cpdir oplist
          
          # luci-app-mosdns 
          #git clone --depth 1 https://github.com/sbwml/luci-app-mosdns openwrt-mos && mv -n openwrt-mos/{*mosdns,v2dat,geo2txt} ./; rm -rf openwrt-mos
          
          # Argon Theme (清理其自带的 git/github 记录)
          git clone --depth 1 https://github.com/jerrykuku/luci-theme-argon.git && rm -rf ./luci-theme-argon/.git ./luci-theme-argon/.github
          # git clone --depth 1 https://github.com/jerrykuku/luci-app-argon-config.git && rm -rf ./luci-app-argon-config/.git ./luci-app-argon-config/.github

          # --- 特殊提取：ZeroTier (使用 Tar 方式直接提取特定目录) ---
          
          # 提取 luci-app-zerotier (界面)
          # --strip-components=2 用于跳过压缩包内的 'luci-master/applications/' 路径层级
          curl -L https://github.com/immortalwrt/luci/archive/refs/heads/master.tar.gz | tar -xz --strip-components=2 --wildcards "*/applications/luci-app-zerotier/"
          sed -i 's|../../luci.mk|$(TOPDIR)/feeds/luci/luci.mk|g' ./luci-app-zerotier/Makefile
          # 2. 提取 zerotier (核心程序)
           # 压缩包内路径是: packages-master/net/zerotier/
           # 我们剥离前两层 (packages-master 和 net)，保留 zerotier 目录
          curl -L https://github.com/immortalwrt/packages/archive/refs/heads/master.tar.gz | tar -xz --strip-components=2 --wildcards "*/net/zerotier/"

      
      # 4. 提交并强制推送
      - name: Push Changes
        run: |
          git add -A
          # 检查是否有文件变更，避免空提交报错
          if ! git diff --cached --quiet; then
            git commit -m "Auto Update: $(date "+%Y-%m-%d %H:%M:%S")"
            # 使用 -f 强制推送，确保在 Actions 环境中覆盖远程分支
            git push
          else
            echo "No changes detected, skipping push."
          fi
