# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit desktop toolchain-funcs xdg

DESCRIPTION="Community edition of the roguelike Brogue"
HOMEPAGE="https://github.com/tmewett/BrogueCE"
SRC_URI="https://github.com/tmewett/BrogueCE/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz"
S="${WORKDIR}/BrogueCE-${PV}"

LICENSE="AGPL-3+ CC-BY-SA-4.0"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	media-libs/libsdl2[video]
	media-libs/sdl2-image[png]
	sys-libs/ncurses:=
"
RDEPEND="${DEPEND}"
BDEPEND="
	virtual/pkgconfig
"

src_compile() {
	emake CC="$(tc-getCC)" CFLAGS="${CFLAGS}" LDFLAGS="${LDFLAGS}" LDLIBS="$($(tc-getPKG_CONFIG) --libs ncurses)" DATADIR=/usr/share/brogue-ce TERMINAL=YES GRAPHICS=YES RELEASE=YES bin/brogue
}

src_install() {
	newbin bin/brogue brogue-ce
	insinto /usr/share/brogue-ce
	doins -r bin/{assets,keymap.txt}
	make_desktop_entry brogue-ce "Brogue CE" brogue-ce "Game;RolePlaying"
	newicon -s 256 bin/assets/icon.png brogue-ce.png
	einstalldocs
}
