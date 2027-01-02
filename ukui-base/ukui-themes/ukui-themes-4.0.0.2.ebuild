# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

UKUI_BUILD=none
inherit meson ukui

DESCRIPTION="GTK, icon and cursor themes of the UKUI desktop"
S="${WORKDIR}/${PN}"

LICENSE="GPL-3"
BDEPEND+="
	dev-lang/sassc
"

src_prepare() {
	ukui_src_prepare
	sed -i "s/find_program('sass')/find_program('sassc')/" themes/ukui-{white,black}/gtk-3.0/meson.build || die
}

src_configure() {
	meson_src_configure
}

src_compile() {
	meson_src_compile
	local css
	while read -r css; do
		bash globaltheme/dtConvert.sh "${css}" || die
	done < <(find globaltheme -name '*.css')
}

src_install() {
	meson_src_install
	ukui_dh_install
	insinto /usr/share/config/themeconfig/token
	find globaltheme -name '*.qml' -exec doins {} + || die
}
