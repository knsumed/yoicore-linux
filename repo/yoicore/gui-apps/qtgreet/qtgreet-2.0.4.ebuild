# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit meson xdg

DESCRIPTION="Qt login screen for greetd, with themes"
HOMEPAGE="https://gitlab.com/marcusbritanicus/QtGreet"
SRC_URI="https://gitlab.com/marcusbritanicus/QtGreet/-/archive/v${PV}/QtGreet-v${PV}.tar.gz -> ${P}.gl.tar.gz"
S="${WORKDIR}/QtGreet-v${PV}"

LICENSE="GPL-3"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	dev-libs/dfl-applications
	dev-libs/dfl-ipc
	dev-libs/dfl-login1
	dev-libs/dfl-utils
	dev-libs/wayqt
	dev-qt/qtbase:6[dbus,gui,opengl,widgets]
	media-video/mpv:=[libmpv]
"
RDEPEND="
	${DEPEND}
	acct-user/greetd
	dev-qt/qtsvg:6
	gui-libs/greetd
	gui-apps/wayland-logout
	gui-wm/wayfire
	x11-themes/adwaita-icon-theme
"
BDEPEND="virtual/pkgconfig"

src_prepare() {
	default
	# an icon theme that is there with every desktop
	sed -i -e 's/^IconTheme = breeze$/IconTheme = Adwaita/' configs/config.ini || die
}

src_configure() {
	local emesonargs=(
		-Duse_qt_version=qt6
		# the user of our greetd does not exist yet at build time
		-Dusername=root
	)
	meson_src_configure
}

src_install() {
	meson_src_install
	keepdir /var/lib/qtgreet
	fowners greetd:greetd /var/lib/qtgreet
}

pkg_postinst() {
	xdg_pkg_postinst
	elog "To use it as the login screen, set in /etc/greetd/config.toml:"
	elog "  command = \"dbus-run-session wayfire --config /etc/qtgreet/wayfire.ini\""
}
