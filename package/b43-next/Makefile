# SPDX-License-Identifier: GPL-2.0-only
# b43-next for the BCM43465 of the Aruba AP-344. Based on the package of
# openwrt/openwrt#26717, but on b43-next's own bus code: b43-next does not
# build b67-next, which has this chip's code, on the kernel's bcma.

include $(TOPDIR)/rules.mk

PKG_NAME:=b43-next
PKG_RELEASE:=1

PKG_SOURCE_PROTO:=git
PKG_SOURCE_URL:=https://github.com/aleferri/b43-next.git
PKG_SOURCE_DATE:=2026-12-17
PKG_SOURCE_VERSION:=a7ca8701962c4b93e514e22a61a462cd18493112
PKG_MIRROR_HASH:=1a0b1a38c7a2533a41a45c94e8dbedf4c2643c6034ff397841ba4a4f8ee8f1d6

PKG_LICENSE:=GPL-2.0-only
PKG_LICENSE_FILES:=LICENSE
PKG_BUILD_PARALLEL:=1

STAMP_CONFIGURED_DEPENDS := $(STAGING_DIR)/usr/include/mac80211-backport/backport/autoconf.h

include $(INCLUDE_DIR)/kernel.mk
include $(INCLUDE_DIR)/package.mk

# The radio firmware is cut out of this image. b67-fwcutter.py checks its MD5.
FW_VERSION:=20261124
FW_FILE:=linux-firmware-$(FW_VERSION).tar.xz

define Download/linux-firmware
  FILE:=$(FW_FILE)
  URL:=@KERNEL/linux/kernel/firmware
  HASH:=2cabe10253005f55bf4bbc0ebb25c0964d66f7c4121ffa47853ff1e70ea1aa54
endef
$(eval $(call Download,linux-firmware))

define KernelPackage/b43-next
  SUBMENU:=Wireless Drivers
  TITLE:=Broadcom BCM4366c0 SoftMAC driver (b43-next, experimental)
  URL:=https://github.com/aleferri/b43-next
  DEPENDS:=@PCI_SUPPORT +kmod-mac80211
  FILES:=$(PKG_BUILD_DIR)/b43-next.ko
endef

define KernelPackage/b43-next/description
 A radio uses it only if /etc/config/b43-next names its PCI address. The
 other radios stay with brcmfmac. Access point on 5 GHz: 20, 40 and 80 MHz,
 HT and VHT, A-MPDU and A-MSDU, WPA2 and WPA3, beamforming to one station.
endef

NOSTDINC_FLAGS := \
	$(KERNEL_NOSTDINC_FLAGS) \
	-I$(STAGING_DIR)/usr/include/mac80211-backport/uapi \
	-I$(STAGING_DIR)/usr/include/mac80211-backport \
	-I$(STAGING_DIR)/usr/include/mac80211/uapi \
	-I$(STAGING_DIR)/usr/include/mac80211 \
	-include backport/autoconf.h \
	-include backport/backport.h

# mac80211 comes from the backports, not from the kernel's .config. No SDIO.
# Kbuild asks for CORDIC, but the ac and ax code does not call it.
define Build/Compile
	+$(KERNEL_MAKE) $(PKG_JOBS) \
		CONFIG_MAC80211=m CONFIG_MMC= CONFIG_CORDIC=m \
		B43_NEXT_PHYS=ac,ax B43_NEXT_DEBUG=y \
		M="$(PKG_BUILD_DIR)" \
		NOSTDINC_FLAGS="$(NOSTDINC_FLAGS)" \
		modules
	$(TAR) -xOf $(DL_DIR)/$(FW_FILE) \
		linux-firmware-$(FW_VERSION)/brcm/brcmfmac4366c-pcie.bin \
		> $(PKG_BUILD_DIR)/brcmfmac4366c-pcie.bin
	python3 $(PKG_BUILD_DIR)/scripts/b67-fwcutter.py \
		$(PKG_BUILD_DIR)/brcmfmac4366c-pcie.bin $(PKG_BUILD_DIR)/fw
endef

define KernelPackage/b43-next/install
	$(INSTALL_DIR) $(1)/lib/firmware/b67 $(1)/etc/config $(1)/etc/init.d
	$(INSTALL_DATA) $(PKG_BUILD_DIR)/fw/*.fw $(1)/lib/firmware/b67/
	$(INSTALL_CONF) ./files/b43-next.config $(1)/etc/config/b43-next
	$(INSTALL_BIN) ./files/b43-next.init $(1)/etc/init.d/b43-next
endef

define KernelPackage/b43-next/conffiles
/etc/config/b43-next
endef

$(eval $(call KernelPackage,b43-next))
