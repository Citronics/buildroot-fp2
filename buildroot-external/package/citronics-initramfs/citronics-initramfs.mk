################################################################################
#
# citronics-initramfs
#
################################################################################

CITRONICS_INITRAMFS_VERSION = $(call qstrip,$(BR2_PACKAGE_CITRONICS_INITRAMFS_VERSION))
CITRONICS_INITRAMFS_SITE = https://github.com/Citronics/initramfs.git
CITRONICS_INITRAMFS_SITE_METHOD = git
CITRONICS_INITRAMFS_LICENSE = GPL-2.0+ (init, functions.sh, mdev.conf), GPL-3.0
CITRONICS_INITRAMFS_LICENSE_FILES = LICENSE

# Everything copied into the initramfs must be installed first
CITRONICS_INITRAMFS_DEPENDENCIES = linux busybox unudhcpd multipath-tools \
	parted e2fsprogs util-linux kmod
ifeq ($(BR2_PACKAGE_EUDEV),y)
CITRONICS_INITRAMFS_DEPENDENCIES += eudev
endif

CITRONICS_INITRAMFS_STAGING = $(@D)/initramfs-root
CITRONICS_INITRAMFS_SRC_DIR = initramfs/usr/share/citronics-initramfs
CITRONICS_INITRAMFS_BINARIES = unudhcpd busybox kpartx dmsetup parted resize2fs \
	blkid sfdisk lsblk partprobe udevd udevadm kmod e2fsck telnetd

CITRONICS_INITRAMFS_BOARD_DIR = $(BR2_EXTERNAL_CITRONICS_PATH)/board/$(patsubst %_defconfig,%,$(notdir $(call qstrip,$(BR2_DEFCONFIG))))
CITRONICS_INITRAMFS_DEVICEINFO = $(or $(call qstrip,$(BR2_PACKAGE_CITRONICS_INITRAMFS_DEVICEINFO)),$(CITRONICS_INITRAMFS_BOARD_DIR)/overlay/usr/share/deviceinfo/deviceinfo)
CITRONICS_INITRAMFS_MODULES = $(call qstrip,$(BR2_PACKAGE_CITRONICS_INITRAMFS_MODULES))

ifneq ($(CITRONICS_INITRAMFS_MODULES),)
# Named modules and their dependencies, as modprobe would load them. The
# target's modules.dep is otherwise only written when the target is
# finalized, after every package. A module built into the kernel has no file
# to copy; a name the kernel does not know fails the build.
define CITRONICS_INITRAMFS_COPY_MODULES
	$(HOST_DIR)/sbin/depmod -b $(TARGET_DIR) $(LINUX_VERSION_PROBED)
	grep -v '^\s*\(#\|$$\)' $(CITRONICS_INITRAMFS_MODULES) | while read -r mod; do \
		deps=$$($(HOST_DIR)/bin/modprobe -d $(TARGET_DIR) -S $(LINUX_VERSION_PROBED) \
			--show-depends "$$mod") || { \
			echo "citronics-initramfs: no kernel module $$mod" >&2; exit 1; }; \
		for path in $$(echo "$$deps" | awk '$$1 == "insmod" { print $$2 }'); do \
			mkdir -p "$(CITRONICS_INITRAMFS_STAGING)$$(dirname "$${path#$(TARGET_DIR)}")"; \
			cp -aL "$$path" "$(CITRONICS_INITRAMFS_STAGING)$${path#$(TARGET_DIR)}" || exit 1; \
		done; \
	done
endef
CITRONICS_INITRAMFS_DEPENDENCIES += host-kmod
else
define CITRONICS_INITRAMFS_COPY_MODULES
	while read -r modpath; do \
		src="$(TARGET_DIR)/lib/modules/$(LINUX_VERSION_PROBED)/$$modpath"; \
		dest="$(CITRONICS_INITRAMFS_STAGING)/lib/modules/$(LINUX_VERSION_PROBED)/$$modpath"; \
		if [ -f "$$src" ]; then \
			mkdir -p "$$(dirname "$$dest")"; \
			cp -aL "$$src" "$$dest"; \
		else \
			echo "Warning: kernel module file $$src not found!"; \
		fi; \
	done < $(CITRONICS_INITRAMFS_PKGDIR)/modules
endef
endif

define CITRONICS_INITRAMFS_INSTALL_TARGET_CMDS
	rm -rf $(CITRONICS_INITRAMFS_STAGING)
	mkdir -p $(CITRONICS_INITRAMFS_STAGING)/{bin,sbin,usr/bin,usr/sbin,lib,etc,proc,sys,dev,tmp,var,run,mnt,root,sysroot}
	chmod 1777 $(CITRONICS_INITRAMFS_STAGING)/tmp $(CITRONICS_INITRAMFS_STAGING)/run

	cp -aL $(@D)/$(CITRONICS_INITRAMFS_SRC_DIR)/* $(CITRONICS_INITRAMFS_STAGING)/
	mkdir -p $(CITRONICS_INITRAMFS_STAGING)/usr/share/deviceinfo
	cp -RaL $(CITRONICS_INITRAMFS_STAGING)/misc $(CITRONICS_INITRAMFS_STAGING)/usr/share/misc
	cp -L $(CITRONICS_INITRAMFS_DEVICEINFO) $(CITRONICS_INITRAMFS_STAGING)/usr/share/deviceinfo/deviceinfo

	mkdir -p $(CITRONICS_INITRAMFS_STAGING)/lib/modules/$(LINUX_VERSION_PROBED)
	$(CITRONICS_INITRAMFS_COPY_MODULES)
	cp -aL $(TARGET_DIR)/lib/modules/$(LINUX_VERSION_PROBED)/modules.* \
		$(CITRONICS_INITRAMFS_STAGING)/lib/modules/$(LINUX_VERSION_PROBED)/
	$(HOST_DIR)/sbin/depmod -b $(CITRONICS_INITRAMFS_STAGING) $(LINUX_VERSION_PROBED)

	for bin in $(CITRONICS_INITRAMFS_BINARIES); do \
		src=""; \
		for dir in usr/sbin sbin usr/bin bin; do \
			if [ -x "$(TARGET_DIR)/$$dir/$$bin" ]; then \
				src="$(TARGET_DIR)/$$dir/$$bin"; \
				break; \
			fi; \
		done; \
		if [ -z "$$src" ]; then \
			echo "Warning: binary $$bin not found in target"; \
		else \
			relpath=$$(realpath --relative-to=$(TARGET_DIR) $$src); \
			mkdir -p "$$(dirname $(CITRONICS_INITRAMFS_STAGING)/$$relpath)"; \
			cp -aL "$$src" "$(CITRONICS_INITRAMFS_STAGING)/$$relpath"; \
			$(CITRONICS_INITRAMFS_PKGDIR)/scripts/copy_libs_for_binary.sh $$src \
				$(TARGET_DIR) $(CITRONICS_INITRAMFS_STAGING) $(TARGET_READELF); \
		fi; \
	done

	cd $(CITRONICS_INITRAMFS_STAGING)/bin && \
		ln -sf busybox sh && \
		ln -sf busybox telnetd && \
		ln -sf busybox getty

	if [ -d $(TARGET_DIR)/usr/lib/udev ]; then \
		cp -R $(TARGET_DIR)/usr/lib/udev $(CITRONICS_INITRAMFS_STAGING)/usr/lib/; \
	fi

	(cd $(CITRONICS_INITRAMFS_STAGING) && \
		find . | cpio -o -H newc --owner root:root) | gzip -9n > $(BINARIES_DIR)/initramfs.gz
endef

$(eval $(generic-package))
