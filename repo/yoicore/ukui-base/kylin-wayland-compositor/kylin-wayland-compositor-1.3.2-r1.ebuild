# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit meson udev

DESCRIPTION="Wayland compositor of the UKUI desktop"
HOMEPAGE="https://gitee.com/openkylin/kylin-wayland-compositor"
SRC_URI="
	mirror://debian/pool/main/k/${PN}/${PN}_${PV}.orig.tar.xz
	https://snapshot.debian.org/archive/debian/20261223T000000Z/pool/main/k/${PN}/${PN}_${PV}.orig.tar.xz
"

LICENSE="HPND LGPL-2.1 MIT"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	dev-libs/glib:2
	dev-libs/json-c:=
	dev-libs/libei
	dev-libs/libinput:=
	dev-libs/openssl:=
	dev-libs/wayland
	gnome-base/librsvg:2
	gui-libs/wlroots:0.20[X,drm,libinput,session,x11-backend]
	media-libs/libdisplay-info:=
	media-libs/libepoxy
	media-libs/libglvnd
	media-libs/libjpeg-turbo:=
	media-libs/libpng:=
	media-libs/mesa
	sys-auth/elogind
	sys-libs/libunwind:=
	virtual/libudev:=
	x11-libs/cairo
	x11-libs/libdrm
	x11-libs/libxcb:=
	x11-libs/libxkbcommon
	x11-libs/pango
	x11-libs/pixman
"
RDEPEND="
	${DEPEND}
	sys-apps/dbus
	sys-apps/xdg-desktop-portal
	x11-base/xwayland
"
BDEPEND="
	app-text/scdoc
	dev-libs/wayland-protocols
	dev-util/wayland-scanner
	sys-devel/gettext
	virtual/pkgconfig
"

src_prepare() {
	default
	sed -i "s:dependency('libsystemd'):dependency('libelogind'):" meson.build || die
	# never initialised but freed: every screenshot of grim ended the session
	sed -i '/^static bool frame_shm_copy/,/^}/{/pixman_region32/d}' src/effect/wlr_screencopy.c || die
	# meson installs it in libexec; there is no systemd user manager
	sed -i -e 's:/usr/bin/:/usr/libexec/:' -e '/^SystemdService=/d' \
		portal/data/org.freedesktop.impl.portal.desktop.wlcom.service || die
	# OpenRC starts no user D-Bus, so the session brings one; the programs of UKUI
	# look for these names
	sed -i -e 's/^Name=.*/Name=UKUI/' -e '/^Comment=/a DesktopNames=UKUI' \
		-e 's/^Exec=/&env XDG_CURRENT_DESKTOP=UKUI XDG_SESSION_DESKTOP=kylin-wlcom XDG_SESSION_TYPE=wayland dbus-run-session /' \
		data/kylin-wlcom.desktop || die
}

src_configure() {
	local emesonargs=(
		-Dexamples=false
		-Ddrm_lease_device=false
		-Dukui_theme=true
	)
	meson_src_configure
}

src_install() {
	meson_src_install
	rm -r "${ED}"/usr/lib/systemd || die
}

pkg_postinst() {
	udev_reload
}

pkg_postrm() {
	udev_reload
}
