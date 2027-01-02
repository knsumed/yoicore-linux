# Copyright 1999-2025 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit cmake xdg

DESCRIPTION="A side bar for showing widgets for C Suite"
HOMEPAGE="https://gitlab.com/cubocore/coreapps/coreaction"
SRC_URI="https://gitlab.com/cubocore/coreapps/coreaction/-/archive/v${PV}/${PN}-v${PV}.tar.bz2"
S="${WORKDIR}/${PN}-v${PV}"

LICENSE="GPL-3+"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	dev-qt/qtbase:6[gui,network,widgets]
	dev-qt/qtsvg:6
	>=gui-libs/libcprime-5.0.0
	>=gui-libs/libcsys-5.0.0
"
RDEPEND="${DEPEND}"

src_prepare() {
	# yoiCore: QSvgWidget is in SvgWidgets (libsystem.so did not load), the
	# default list names a plugin that does not exist, the calendar copies its
	# lists into a folder that nothing creates
	sed -i -e 's/Qt6::Svg /&Qt6::SvgWidgets /' \
		-e 's/^find_package( Qt6Svg REQUIRED )/&\nfind_package( Qt6SvgWidgets REQUIRED )/' system/CMakeLists.txt || die
	sed -i '/libbacklight/{N;s/"[^"]*libbacklight\.so"\n *<< //}' app/settings.cpp || die
	sed -i 's/^\tQDir configPath(.*/&\n\tconfigPath.mkpath("coreapps");/' calendar/wcalendar.cpp || die
	cmake_src_prepare
}
