# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit meson

DESCRIPTION="Tiling Wayland compositor for the keyboard, inspired by ratpoison"
HOMEPAGE="https://github.com/project-repo/cagebreak"
SRC_URI="https://github.com/project-repo/cagebreak/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"
IUSE="X"
# they check the developers' machine, not the program
RESTRICT="test"

DEPEND="
	dev-libs/libevdev
	dev-libs/libinput:=
	dev-libs/wayland
	gui-libs/wlroots:0.20[libinput,X?]
	media-libs/fontconfig
	virtual/libudev:=
	x11-libs/cairo
	x11-libs/libxkbcommon
	x11-libs/pango
	x11-libs/pixman
"
RDEPEND="${DEPEND}"
BDEPEND="
	app-text/scdoc
	dev-libs/wayland-protocols
	dev-util/wayland-scanner
	virtual/pkgconfig
"

src_prepare() {
	default
	sed -i -e "/install_data('LICENSE'/d" meson.build || die
}

src_configure() {
	local emesonargs=(
		-Dman-pages=true
		$(meson_use X xwayland)
	)
	meson_src_configure
}

src_install() {
	meson_src_install

	# yoiCore: upstream ships no session file; the session needs its own D-Bus
	insinto /usr/share/wayland-sessions
	newins - cagebreak.desktop <<-EOF
		[Desktop Entry]
		Name=Cagebreak
		Comment=Tiling Wayland compositor inspired by ratpoison
		Exec=dbus-run-session cagebreak
		Type=Application
		DesktopNames=cagebreak;wlroots
	EOF
}
