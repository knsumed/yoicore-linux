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

RDEPEND="
	sys-auth/elogind
	virtual/udev
"
DEPEND="sys-auth/elogind"
BDEPEND="virtual/pkgconfig"

src_prepare() {
	default
	sed -i 's/libsystemd/libelogind/' Makefile || die
}

src_compile() {
	# elogind lets the user of the session write, the udev rule the "video" group.
	emake CC="$(tc-getCC)" ENABLE_SYSTEMD=1
}

src_install() {
	emake ENABLE_SYSTEMD=1 INSTALL_UDEV_RULES=1 DESTDIR="${D}" PREFIX="${EPREFIX}/usr" UDEVDIR="$(get_udevdir)/rules.d" install
	einstalldocs
}

pkg_postinst() {
	udev_reload
	elog "Outside a desktop session, only the \"video\" group can change the brightness."
}

pkg_postrm() {
	udev_reload
}
