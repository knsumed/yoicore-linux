# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="yoiCore-linux artwork: logo, terminal logo, GRUB theme, fastfetch config"
HOMEPAGE="https://forge.yoicore.invalid/yoicore/yoicore-linux"
# Same source archive as app-admin/yoi (`make dist`, `make manifest`).
SRC_URI="https://forge.yoicore.invalid/yoicore/yoicore-linux/archive/v${PV}.tar.gz -> yoicore-linux-${PV}.tar.gz"
S="${WORKDIR}/yoicore-linux-${PV}/branding"

# Artwork: CC BY-SA 4.0 (architecture C31).
LICENSE="CC-BY-SA-4.0"
SLOT="0"
KEYWORDS="amd64"
RESTRICT="mirror"

src_install() {
	insinto /usr/share/yoicore
	doins yoi-logo.png yoi-logo-transparent.png yoi-ascii.txt yoi-ascii.ans

	# GRUB theme; yoi-installer sets GRUB_THEME to it in /etc/default/grub.
	insinto /usr/share/grub/themes/yoicore
	doins grub/theme.txt grub/*.png grub/*.pf2

	# System-wide fastfetch config ($XDG_CONFIG_DIRS defaults to /etc/xdg);
	# it reads its logo from /usr/share/yoicore/yoi-ascii.txt.
	insinto /etc/xdg/fastfetch
	doins fastfetch/config.jsonc

	dodoc README.md
}
