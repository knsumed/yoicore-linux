# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

LUA_COMPAT=( lua5-4 )

inherit fcaps lua-single meson

DESCRIPTION="sway with a scrolling layout in the style of PaperWM"
HOMEPAGE="https://github.com/dawsers/scroll"
SRC_URI="https://github.com/dawsers/scroll/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"
IUSE="+tray wallpapers X"
REQUIRED_USE="${LUA_REQUIRED_USE}"
RESTRICT="test"

# the bundled wlroots 0.21 is changed by upstream: no system copy can be used
DEPEND="
	${LUA_DEPS}
	>=dev-libs/json-c-0.13:0=
	dev-libs/libevdev
	>=dev-libs/libinput-1.26.0:0=
	dev-libs/libpcre2
	>=dev-libs/wayland-1.24.0
	media-libs/libdisplay-info:=
	media-libs/libglvnd
	media-libs/mesa[opengl]
	sys-auth/seatd:=
	virtual/libudev:=
	x11-libs/cairo
	x11-libs/gdk-pixbuf:2
	>=x11-libs/libdrm-2.4.129
	>=x11-libs/libxkbcommon-1.8.0:0=
	x11-libs/pango
	>=x11-libs/pixman-0.43.0
	tray? ( sys-auth/elogind )
	X? (
		x11-base/xwayland
		x11-libs/libxcb:0=
		x11-libs/xcb-util-wm
		x11-libs/xcb-util-renderutil
	)
"
RDEPEND="
	${DEPEND}
	sys-apps/dbus
	x11-misc/dex
	x11-misc/xkeyboard-config
	wallpapers? ( gui-apps/swaybg )
"
BDEPEND="
	>=app-text/scdoc-1.9.2
	>=dev-libs/wayland-protocols-1.48
	dev-util/wayland-scanner
	sys-apps/hwdata
	virtual/pkgconfig
"

FILECAPS=( cap_sys_nice usr/bin/scroll )

src_prepare() {
	default
	# yoiCore: OpenRC starts no user D-Bus, so the session brings its own
	sed -i -e 's|^Exec=|Exec=dbus-run-session |' scroll.desktop || die
	# yoiCore: the terminal of the default configuration, as in sway
	sed -i -e 's|^set $term kitty|set $term foot|' \
		-e 's|$filemanager$|thunar|' \
		-e 's|^# include @sysconfdir@/scroll/config.d/\*|include @sysconfdir@/scroll/config.d/*|' \
		config.in || die
	grep -q '^include @sysconfdir@/scroll/config.d' config.in || die
}

src_configure() {
	local emesonargs=(
		-Dman-pages=enabled
		-Dgdk-pixbuf=enabled
		$(meson_feature tray)
		$(meson_use wallpapers default-wallpaper)
		-Dsd-bus-provider=$(usex tray libelogind auto)
		-Dwlroots:werror=false
		-Dwlroots:default_library=static
		-Dwlroots:examples=false
		-Dwlroots:xwayland=$(usex X enabled disabled)
		-Dwlroots:backends=drm,libinput$(usev X ,x11)
		-Dwlroots:renderers=gles2
		-Dwlroots:session=enabled
		-Dwlroots:xcb-errors=disabled
		-Dwlroots:icc-profile=disabled
		-Dwlroots:libliftoff=disabled
	)
	meson_src_configure
}

src_install() {
	meson_src_install --skip-subprojects

	# yoiCore: programs of /etc/xdg/autostart (sound, network, passwords)
	insinto /etc/scroll/config.d
	newins - 50-yoicore.conf <<-EOF
		exec dbus-update-activation-environment WAYLAND_DISPLAY DISPLAY XDG_CURRENT_DESKTOP SCROLLSOCK && dex --autostart --environment scroll
	EOF

	insinto /usr/share/xdg-desktop-portal
	newins - scroll-portals.conf <<-EOF
		[preferred]
		default=gtk
		org.freedesktop.impl.portal.ScreenCast=wlr
		org.freedesktop.impl.portal.Screenshot=wlr
		org.freedesktop.impl.portal.Secret=gnome-keyring;
	EOF
}
