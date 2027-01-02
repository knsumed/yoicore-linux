# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit meson xdg

DESCRIPTION="Lightweight text editor written in Lua"
HOMEPAGE="https://github.com/lite-xl/lite-xl"
SRC_URI="
	https://github.com/lite-xl/lite-xl/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	dev-lang/lua:5.4
	dev-libs/libpcre2:=
	media-libs/freetype:2
	media-libs/libsdl3
"
RDEPEND="${DEPEND}"
BDEPEND="
	virtual/pkgconfig
"

src_configure() {
	local emesonargs=(
		-Duse_system_lua=true
		--wrap-mode=nofallback
	)
	meson_src_configure
}
