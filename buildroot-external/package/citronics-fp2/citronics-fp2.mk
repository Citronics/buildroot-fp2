################################################################################
#
# citronics-fp2
#
################################################################################

CITRONICS_FP2_VERSION = 9bf462136cb0f613b22efdc4bdd0efafcf928b9f
CITRONICS_FP2_SITE = https://github.com/Citronics/deb-packages.git
CITRONICS_FP2_SITE_METHOD = git
CITRONICS_FP2_LICENSE = GPL-2.0+
CITRONICS_FP2_LICENSE_FILES = \
	meta-packages/citronics-lime-fp2/usr/share/doc/citronics-lime-fp2/copyright

CITRONICS_FP2_NET_ID = $(@D)/meta-packages/citronics-net-id
CITRONICS_FP2_LIME = $(@D)/meta-packages/citronics-lime-fp2

define CITRONICS_FP2_INSTALL_TARGET_CMDS
	$(INSTALL) -D -m 0755 $(CITRONICS_FP2_NET_ID)/usr/libexec/citronics-net-id \
		$(TARGET_DIR)/usr/libexec/citronics-net-id
	$(INSTALL) -D -m 0755 $(CITRONICS_FP2_NET_ID)/usr/libexec/citronics-wlan-mac \
		$(TARGET_DIR)/usr/libexec/citronics-wlan-mac
	$(INSTALL) -D -m 0644 $(CITRONICS_FP2_NET_ID)/usr/lib/udev/rules.d/70-citronics-wlan-mac.rules \
		$(TARGET_DIR)/usr/lib/udev/rules.d/70-citronics-wlan-mac.rules
	$(INSTALL) -D -m 0755 $(CITRONICS_FP2_LIME)/usr/libexec/usb-gadget-setup \
		$(TARGET_DIR)/usr/libexec/usb-gadget-setup
	$(INSTALL) -D -m 0755 $(CITRONICS_FP2_PKGDIR)/citronics-usb0-up \
		$(TARGET_DIR)/usr/libexec/citronics-usb0-up
	$(INSTALL) -D -m 0644 $(CITRONICS_FP2_PKGDIR)/71-citronics-usb0.rules \
		$(TARGET_DIR)/usr/lib/udev/rules.d/71-citronics-usb0.rules
	$(INSTALL) -D -m 0644 $(CITRONICS_FP2_PKGDIR)/80-usb-gadget.rules \
		$(TARGET_DIR)/usr/lib/udev/rules.d/80-usb-gadget.rules
endef

ifeq ($(BR2_PACKAGE_CITRONICS_FP2_POWER_BUDGET),y)
define CITRONICS_FP2_INSTALL_POWER_BUDGET
	$(INSTALL) -D -m 0755 $(CITRONICS_FP2_LIME)/usr/libexec/citronics-power-budget \
		$(TARGET_DIR)/usr/libexec/citronics-power-budget
	$(INSTALL) -D -m 0644 $(CITRONICS_FP2_PKGDIR)/80-citronics-power-budget.rules \
		$(TARGET_DIR)/usr/lib/udev/rules.d/80-citronics-power-budget.rules
endef
CITRONICS_FP2_POST_INSTALL_TARGET_HOOKS += CITRONICS_FP2_INSTALL_POWER_BUDGET
define CITRONICS_FP2_INSTALL_INIT_POWER_BUDGET
	$(INSTALL) -D -m 0755 $(CITRONICS_FP2_PKGDIR)/S11citronics-power-budget \
		$(TARGET_DIR)/etc/init.d/S11citronics-power-budget
endef
endif

define CITRONICS_FP2_INSTALL_INIT_SYSV
	$(INSTALL) -D -m 0755 $(CITRONICS_FP2_PKGDIR)/S38citronics-net-id \
		$(TARGET_DIR)/etc/init.d/S38citronics-net-id
	$(CITRONICS_FP2_INSTALL_INIT_POWER_BUDGET)
endef

$(eval $(generic-package))
