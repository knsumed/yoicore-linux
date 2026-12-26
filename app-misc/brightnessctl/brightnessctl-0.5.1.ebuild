# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit toolchain-funcs udev

DESCRIPTION="Read and control device brightness (backlight, LEDs)"
HOMEPAGE="https://github.com/Hummer12007/brightnessctl"
SRC_URI="https://github.com/Hummer12007/brightnessctl/archive/${PV}.tar.gz -> ${P}.tar.gz"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="virtual/udev"

src_compile() {
	# No logind on OpenRC: the udev rule lets the "video" group write.
	emake CC="$(tc-getCC)"
}

src_install() {
	emake DESTDIR="${D}" PREFIX="${EPREFIX}/usr" UDEVDIR="$(get_udevdir)/rules.d" install
	einstalldocs
}

pkg_postinst() {
	udev_reload
	elog "Users in the \"video\" group can change the brightness."
}

pkg_postrm() {
	udev_reload
}
