# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

UKUI_DEB=2
UKUI_BUILD=qmake
inherit autotools ukui

DESCRIPTION="Common and log libraries of the UKUI desktop"

LICENSE="Apache-2.0 GPL-3+"

DEPEND="
	dev-libs/glib:2
	dev-libs/gsettings-qt
	dev-libs/iniparser:=
	dev-qt/qtbase:6[dbus]
"
RDEPEND="${DEPEND}"

src_prepare() {
	ukui_src_prepare
	eautoreconf
}

src_configure() {
	# upstream names the library in CFLAGS, where the linker does not see it
	LIBS="-liniparser" econf --disable-static \
		--includedir="${EPREFIX}/usr/include/ukuisdk" \
		--bindir="${EPREFIX}/usr/libexec"

	cd src/log4qt || die
	ukui_src_configure
}

src_compile() {
	emake
	emake -C src/log4qt
}

src_install() {
	default
	cd src/log4qt || die
	ukui_src_install
}
