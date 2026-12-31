# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

PYTHON_COMPAT=( python3_{12..14} )

inherit gnome2-utils meson python-single-r1 vala xdg

DESCRIPTION="Additional applets for the panel of the Budgie desktop"
HOMEPAGE="https://github.com/UbuntuBudgie/budgie-extras"
SRC_URI="https://github.com/UbuntuBudgie/${PN}/releases/download/v${PV}/${P}.tar.xz"

LICENSE="GPL-3+"
SLOT="0"
KEYWORDS="amd64"
REQUIRED_USE="${PYTHON_REQUIRED_USE}"

DEPEND="
	budgie-base/budgie-desktop
	dev-libs/appstream:=
	dev-libs/glib:2
	dev-libs/granite6
	dev-libs/json-glib
	dev-libs/keybinder:3
	dev-libs/libgee:0.8=
	dev-libs/libpeas:2[vala]
	gnome-base/gnome-menus:3
	gnome-base/gnome-settings-daemon
	gui-libs/gtk-layer-shell[vala]
	gui-libs/libhandy:1
	net-libs/libnma[vala]
	net-libs/libsoup:3.0
	net-misc/networkmanager
	x11-libs/cairo
	x11-libs/gdk-pixbuf:2
	x11-libs/gtk+:3[wayland]
	x11-libs/libnotify
	x11-libs/pango
	xfce-base/libxfce4windowing:=[vala]
"
RDEPEND="
	${DEPEND}
	${PYTHON_DEPS}
	dev-libs/libpeas:2[python]
	gnome-extra/zenity
	gui-apps/wf-recorder
	media-sound/vorbis-tools[ogg123]
	x11-misc/xdg-utils
	x11-misc/xprintidle
	x11-themes/sound-theme-freedesktop
	$(python_gen_cond_dep '
		dev-python/cairosvg[${PYTHON_USEDEP}]
		dev-python/dbus-python[${PYTHON_USEDEP}]
		dev-python/pillow[${PYTHON_USEDEP}]
		dev-python/psutil[${PYTHON_USEDEP}]
		dev-python/pycairo[${PYTHON_USEDEP}]
		dev-python/pygobject:3[${PYTHON_USEDEP}]
		dev-python/pyudev[${PYTHON_USEDEP}]
		dev-python/svgwrite[${PYTHON_USEDEP}]
	')
"
BDEPEND="
	$(vala_depend)
	dev-util/glib-utils
	dev-util/intltool
	sys-devel/gettext
	virtual/pkgconfig
"

src_prepare() {
	default
	vala_setup
}

src_configure() {
	local emesonargs=(
		-Dfor-wayland=true
		# Only holds settings of applets that need X11.
		-Dwith-default-schema=false
	)
	meson_src_configure
}

src_install() {
	meson_src_install
	python_optimize "${ED}"/usr/lib/budgie-desktop/plugins

	# yoiCore: its program, auto_workspace, is only built for X11
	rm "${ED}"/etc/xdg/autostart/visualspace-autostart.desktop || die

	# yoiCore: keep the applets' helpers out of the other desktops.
	local f
	for f in "${ED}"/etc/xdg/autostart/*.desktop "${ED}"/usr/share/applications/*.desktop; do
		grep -q ^OnlyShowIn= "${f}" || sed -i '$a OnlyShowIn=Budgie;' "${f}" || die
	done
}

pkg_postinst() {
	xdg_pkg_postinst
	gnome2_schemas_update
}

pkg_postrm() {
	xdg_pkg_postrm
	gnome2_schemas_update
}
