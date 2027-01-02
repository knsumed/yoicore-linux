# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="Catppuccin themes for GRUB"
HOMEPAGE="https://github.com/catppuccin/grub"
SRC_URI="https://github.com/catppuccin/grub/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz"
S="${WORKDIR}/grub-${PV}"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	sys-boot/grub:2
"

src_install() {
	insinto /usr/share/grub/themes
	doins -r src/catppuccin-*-grub-theme
	einstalldocs
}

pkg_postinst() {
	elog "Set the theme in /etc/default/grub, for example:"
	elog "  GRUB_THEME=\"/usr/share/grub/themes/catppuccin-mocha-grub-theme/theme.txt\""
	elog "then run grub-mkconfig."
}
