#!/bin/bash
# DIY脚本
# https://github.com/P3TERX/Actions-OpenWrt
# 文件名: diy-part2.sh
# 功能说明: OpenWrt DIY脚本第2部分（更新feeds之后）
# 版权: (c) 2019-2024 P3TERX <https://p3terx.com>
# 基于 MIT 开源协议，详见 /LICENSE

# 修改默认IP地址
#sed -i 's/192.168.1.1/192.168.100.1/g' package/base-files/files/bin/config_generate


# 修改默认主题为 argon（路径不存在时跳过，不中断编译）
sed -i 's/luci-theme-bootstrap/luci-theme-argon/g' feeds/luci/collections/luci/Makefile 2>/dev/null || true

# 启用 IPv4 策略路由（直接写入内核 platform config，绕过 make defconfig 的依赖检查）
# CONFIG_KERNEL_IP_ADVANCED_ROUTER 在 OpenWrt Config.in 中无对应 wrapper，必须用此方式
#for cfg in target/linux/msm89xx/config-*; do
#  grep -q 'CONFIG_IP_ADVANCED_ROUTER' "$cfg" || echo 'CONFIG_IP_ADVANCED_ROUTER=y' >> "$cfg"
#  grep -q 'CONFIG_IP_MULTIPLE_TABLES' "$cfg" || echo 'CONFIG_IP_MULTIPLE_TABLES=y' >> "$cfg"
#done


# 临时添加的插件
# git clone https://github.com/lkiuyu/luci-app-cpu-perf package/luci-app-cpu-perf
# git clone https://github.com/lkiuyu/luci-app-cpu-status package/luci-app-cpu-status
# git clone https://github.com/gSpotx2f/luci-app-cpu-status-mini package/luci-app-cpu-status-mini
# git clone https://github.com/lkiuyu/luci-app-temp-status package/luci-app-temp-status
# git clone https://github.com/lkiuyu/DbusSmsForwardCPlus package/DbusSmsForwardCPlus
# 补回上游从 packages feed 移至主仓库的 libffi 包
if [ ! -d package/libs/libffi ]; then
  git clone --depth 1 --filter=blob:none --sparse https://github.com/immortalwrt/immortalwrt.git /tmp/imm_libffi
  git -C /tmp/imm_libffi sparse-checkout set package/libs/libffi
  cp -r /tmp/imm_libffi/package/libs/libffi package/libs/libffi
  rm -rf /tmp/imm_libffi
fi

# ===== 去除 luci-proto-modemmanager =====
# openstick-tweaks 的 DEPENDS 里带了条件依赖 +PACKAGE_luci:luci-proto-modemmanager，
# 只要固件选了 luci，Kconfig 就会把它强制拉进来（所以 ufi003.config 写 "is not set" 也没用）。
# 这里把该依赖去掉，让 .config 里的关闭真正生效。
# 只移除 LuCI 前端；modemmanager 守护进程与其 netifd 拨号脚本（lib/netifd/proto/modemmanager.sh）保留，4G 上网不受影响。
for mk in feeds/*/utils/openstick-tweaks/Makefile; do
  [ -f "$mk" ] || continue
  sed -i 's/+PACKAGE_luci:luci-proto-modemmanager//g' "$mk" || true
  echo "[DIY] 已从 $mk 移除 luci-proto-modemmanager 依赖"
done
