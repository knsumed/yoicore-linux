# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

PYTHON_COMPAT=( python3_{12..14} )

inherit gnome2-utils meson python-single-r1 vala xdg

DESCRIPTION="Desktop environment with a panel, a notification center and a labwc session"
HOMEPAGE="https://buddiesofbudgie.org https://github.com/BuddiesOfBudgie/budgie-desktop"
SRC_URI="https://github.com/BuddiesOfBudgie/${PN}/releases/download/v${PV}/${PN}-v${PV}.tar.xz"
S="${WORKDIR}/${PN}-${PV}"

LICENSE="GPL-2+ LGPL-2.1+"
SLOT="0"
KEYWORDS="amd64"
REQUIRED_USE="${PYTHON_REQUIRED_USE}"

DEPEND="
	>=dev-libs/glib-2.84:2[introspection]
	dev-libs/libgee:0.8=
	>=dev-libs/libpeas-2:2[vala]
	gnome-base/gnome-desktop:3=
	gnome-base/gnome-settings-daemon
	gnome-base/gsettings-desktop-schemas
	gnome-base/libgtop:2=
	gui-libs/gtk-layer-shell[introspection,vala]
	media-libs/gstreamer:1.0
	media-libs/libcanberra
	media-libs/libcanberra-gtk3
	media-libs/libpulse[glib]
	sys-apps/accountsservice
	sys-apps/util-linux
	sys-auth/polkit
	sys-power/upower:=
	x11-libs/cairo
	x11-libs/gdk-pixbuf:2
	x11-libs/gtk+:3[X,introspection,wayland]
	x11-libs/libnotify
	x11-libs/pango
	>=xfce-base/libxfce4windowing-4.20.4:=[introspection,vala]
"
# The programs of the first block are called by the session itself.
RDEPEND="
	${DEPEND}
	${PYTHON_DEPS}
	gnome-extra/zenity
	gui-apps/grim
	gui-apps/gtklock
	gui-apps/slurp
	gui-apps/swaybg[gdk-pixbuf]
	gui-apps/swayidle
	gui-apps/wdisplays
	gui-apps/wlopm
	gui-wm/labwc
	x11-wm/mutter
	media-gfx/imagemagick[png]
	x11-apps/mesa-progs
	x11-misc/gammastep

	budgie-base/budgie-backgrounds
	budgie-base/budgie-control-center
	budgie-base/budgie-desktop-services
	budgie-base/budgie-session
	sys-apps/dbus
	sys-apps/xdg-desktop-portal-gtk
	gui-libs/xdg-desktop-portal-wlr
	x11-themes/materia-theme
	x11-themes/papirus-icon-theme
	$(python_gen_cond_dep '
		dev-python/dbus-python[${PYTHON_USEDEP}]
		dev-python/psutil[${PYTHON_USEDEP}]
		dev-python/pygobject:3[${PYTHON_USEDEP}]
	')
"
BDEPEND="
	$(vala_depend)
	dev-lang/sassc
	dev-libs/gobject-introspection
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
		-Dwith-gtk-doc=false
		# Looked up at run time, listed in RDEPEND.
		-Dwith-runtime-dependencies=false
		# yoiCore: not built by our gnome-settings-daemon.
		-Dgsd-components-excluded=Smartcard,Wwan
	)
	meson_src_configure
}

src_install() {
	meson_src_install
	# yoiCore: passwords of Flatpak programs
	printf '\n%s\n' "org.freedesktop.impl.portal.Secret=gnome-keyring;" >> "${ED}"/usr/share/xdg-desktop-portal/budgie-portals.conf || die
	python_fix_shebang "${ED}"/usr/libexec/budgie-desktop/labwc-bridge
	python_optimize "${ED}"/usr/libexec/budgie-desktop/labwc_bridge

	insinto /usr/share/glib-2.0/schemas
	doins "${FILESDIR}"/30_yoicore.budgie-desktop.gschema.override
}

pkg_postinst() {
	xdg_pkg_postinst
	gnome2_schemas_update
}

pkg_postrm() {
	xdg_pkg_postrm
	gnome2_schemas_update
}
