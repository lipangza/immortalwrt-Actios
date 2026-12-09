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

# ===== 去除 4G（管理 + 驱动 + 库）=====
# openstick-tweaks 是 ufi003 设备 profile 强制带的包，它的 DEPENDS 里有：
#   +qmi-modem-410-init  +PACKAGE_luci:luci-proto-modemmanager
# 不删这两条，make defconfig 会把 qmi-modem-410-init / modemmanager / luci-proto-modemmanager 重新选上，
# 导致 ufi003.config 里的关闭失效。此处只改 feed 里的依赖，不装任何新东西。
for mk in feeds/*/utils/openstick-tweaks/Makefile; do
  [ -f "$mk" ] || continue
  sed -i 's/+qmi-modem-410-init//g; s/+PACKAGE_luci:luci-proto-modemmanager//g' "$mk" || true
  echo "[DIY] 已从 $mk 移除 4G 相关依赖"
done

# openstick-tweaks 的 uci-defaults 会建一个 proto=modemmanager 的 modem 接口，
# 4G 去掉后该协议不存在，LuCI 接口页会显示未知协议。改成 proto=none，留个空壳不报错。
for tw in feeds/*/utils/openstick-tweaks/files/openstick_tweak; do
  [ -f "$tw" ] || continue
  sed -i "s/uci set network.modem.proto='modemmanager'/uci set network.modem.proto='none'/" "$tw" || true
  echo "[DIY] 已把 $tw 里的 modem 接口协议改为 none"
done
