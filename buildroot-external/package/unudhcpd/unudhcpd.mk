################################################################################
#
# Unudhcpd
#
################################################################################

# The unudhcpd of the Citronics Debian images (Citronics/unudhcpd-deb)
UNUDHCPD_VERSION = 128773d566d9722c9db38c02c22210d3e4c4f93a
UNUDHCPD_SITE = https://gitlab.com/postmarketOS/unudhcpd.git
UNUDHCPD_SITE_METHOD = git
UNUDHCPD_LICENSE = GPL-3.0
UNUDHCPD_LICENSE_FILES = LICENSE

$(eval $(meson-package))
