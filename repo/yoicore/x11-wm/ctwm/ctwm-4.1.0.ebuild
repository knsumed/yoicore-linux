# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit cmake desktop

DESCRIPTION="Claude's Tab Window Manager: twm with several workspaces"
HOMEPAGE="https://www.ctwm.org/"
SRC_URI="https://www.ctwm.org/dist/${P}.tar.xz"

LICENSE="HPND"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	media-libs/libjpeg-turbo:=
	x11-libs/libICE
	x11-libs/libSM
	x11-libs/libX11
	x11-libs/libXext
	x11-libs/libXmu
	x11-libs/libXpm
	x11-libs/libXrandr
"
RDEPEND="
	${DEPEND}
	sys-devel/m4
	x11-misc/wm-session
"
BDEPEND="
	app-alternatives/yacc
	app-alternatives/lex
	sys-devel/m4
"

src_configure() {
	local mycmakeargs=(
		-DETCDIR="${EPREFIX}/etc/X11/ctwm"
		-DDOCDIR="${EPREFIX}/usr/share/doc/${PF}"
		-DEXAMPLEDIR="${EPREFIX}/usr/share/ctwm/examples"
		-DMANDIR="${EPREFIX}/usr/share/man"
	)
	cmake_src_configure
}

src_install() {
	cmake_src_install
	gunzip "${ED}"/usr/share/man/man1/ctwm.1.gz || die
	insinto /etc/X11/ctwm
	doins system.ctwmrc
	# yoiCore: upstream ships no session file
	make_session_desktop CTWM wm-session -s tint2 ctwm ctwm
}
