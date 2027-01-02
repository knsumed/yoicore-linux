# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

LUA_COMPAT=( lua5-4 )

inherit cmake lua-single xdg

DESCRIPTION="Advanced color picker"
HOMEPAGE="http://www.gpick.org"
SRC_URI="
	https://github.com/thezbyg/gpick/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
"

LICENSE="BSD"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	${LUA_DEPS}
	dev-libs/boost:=
	dev-libs/expat
	dev-libs/glib:2
	x11-libs/gtk+:3
"
RDEPEND="${DEPEND}"
BDEPEND="
	dev-util/ragel
	sys-devel/gettext
	virtual/pkgconfig
"

REQUIRED_USE="${LUA_REQUIRED_USE}"

src_prepare() {
	# without git the build needs the version from this file
	echo "${PV}" > .version || die
	# yoiCore: without saved settings this map does not exist and it crashed at the first start
	sed -i -e '/auto options = m_settings.getMap("gpick.options");/d' \
		-e 's/= options->get\(String\|Bool\)("\(hex_case\|css_\)/= m_settings.get\1("gpick.options.\2/' \
		source/GlobalState.cpp || die
	cmake_src_prepare
}

src_configure() {
	local mycmakeargs=(
		-DLUA_TYPE=C
		-DPREFER_VERSION_FILE=ON
	)
	cmake_src_configure
}
