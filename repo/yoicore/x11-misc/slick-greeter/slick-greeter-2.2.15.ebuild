# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

PYTHON_COMPAT=( python3_{13..14} )

inherit gnome2-utils meson python-single-r1 vala

DESCRIPTION="LightDM login screen of Linux Mint"
HOMEPAGE="https://github.com/linuxmint/slick-greeter"
SRC_URI="https://github.com/linuxmint/slick-greeter/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz"

LICENSE="GPL-3"
SLOT="0"
KEYWORDS="amd64"
REQUIRED_USE="${PYTHON_REQUIRED_USE}"

DEPEND="
	>=dev-libs/glib-2.44:2
	media-libs/libcanberra
	x11-libs/cairo
	>=x11-libs/gtk+-3.20:3[X]
	x11-libs/libX11
	x11-libs/libXext
	x11-libs/pixman
	>=x11-misc/lightdm-1.12.0[introspection]
"
RDEPEND="
	${DEPEND}
	${PYTHON_DEPS}
	x11-themes/adwaita-icon-theme
"
BDEPEND="
	$(vala_depend)
	sys-devel/gettext
	virtual/pkgconfig
"

src_prepare() {
	default
	vala_setup
	# yoiCore: our lightdm has no Vala binding, make it from its introspection data
	mkdir -p "${T}"/vapi || die
	"${VAPIGEN}" --directory="${T}"/vapi --library=liblightdm-gobject-1 --pkg=gio-2.0 \
		"${ESYSROOT}"/usr/share/gir-1.0/LightDM-1.gir || die
	sed -i -e "/^vala_args = \[/a\    '--vapidir', '${T}/vapi'," src/meson.build || die
	sed -i -e '/postinstall/d' meson.build || die
}

src_install() {
	meson_src_install
	python_fix_shebang "${ED}"/usr/bin
}

pkg_postinst() {
	gnome2_schemas_update
	elog "To use it, set greeter-session=slick-greeter in the [Seat:*] section"
	elog "of /etc/lightdm/lightdm.conf."
}

pkg_postrm() {
	gnome2_schemas_update
}
