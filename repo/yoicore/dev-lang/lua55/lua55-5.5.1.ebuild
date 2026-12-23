# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit toolchain-funcs

DESCRIPTION="Lua 5.5 as a static library, for programs that embed exactly this version"
HOMEPAGE="https://www.lua.org/"
SRC_URI="https://www.lua.org/ftp/lua-${PV}.tar.gz"
S="${WORKDIR}/lua-${PV}"

# Not a slot of dev-lang/lua: packages that take any Lua would move to it.
LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

src_compile() {
	emake -C src liblua.a CC="$(tc-getCC)" AR="$(tc-getAR) rcu" RANLIB="$(tc-getRANLIB)" \
		MYCFLAGS="${CFLAGS} -fPIC -DLUA_USE_LINUX"
}

src_install() {
	newlib.a src/liblua.a liblua5.5.a
	insinto /usr/include/lua5.5
	doins src/{lua.h,luaconf.h,lualib.h,lauxlib.h,lua.hpp}
	insinto /usr/$(get_libdir)/pkgconfig
	newins - lua5.5.pc <<-EOF
		Name: Lua
		Description: An Extensible Extension Language
		Version: ${PV}
		Libs: -L${EPREFIX}/usr/$(get_libdir) -llua5.5 -lm -ldl
		Cflags: -I${EPREFIX}/usr/include/lua5.5
	EOF
	dodoc README
}
