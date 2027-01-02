# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

UKUI_BUILD=none
inherit meson ukui

DESCRIPTION="Wallpapers of the UKUI desktop"
S="${WORKDIR}/ukui-${PN}-525cd36"

LICENSE="CC-BY-SA-3.0"
BDEPEND+="
	sys-devel/gettext
"

src_configure() {
	meson_src_configure
}

src_compile() {
	meson_src_compile
}

src_install() {
	meson_src_install
	# the default picture of MATE may not be installed; "zoom" leaves borders in peony
	insinto /usr/share/glib-2.0/schemas
	newins - 50_ukui-wallpapers.gschema.override <<-EOF
		[org.mate.background:UKUI]
		picture-filename='${EPREFIX}/usr/share/backgrounds/fluent-color.png'
		picture-options='scaled'

		[org.ukui.screensaver]
		background='${EPREFIX}/usr/share/backgrounds/fluent-color.png'
	EOF
}
