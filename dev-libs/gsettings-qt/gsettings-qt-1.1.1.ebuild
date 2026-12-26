# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit cmake

DESCRIPTION="Qt 6 bindings for GSettings"
HOMEPAGE="https://gitlab.com/ubports/development/core/gsettings-qt"
SRC_URI="
	mirror://debian/pool/main/g/gsettings-qt/gsettings-qt_${PV}.orig.tar.bz2
	https://snapshot.debian.org/archive/debian/20261223T000000Z/pool/main/g/gsettings-qt/gsettings-qt_${PV}.orig.tar.bz2
"
S="${WORKDIR}/${PN}-v${PV}"

LICENSE="LGPL-3"
SLOT="0"
KEYWORDS="amd64"

# the tests need a display
RESTRICT="test"

DEPEND="
	dev-libs/glib:2
	dev-qt/qtbase:6
	dev-qt/qtdeclarative:6
"
RDEPEND="${DEPEND}"
BDEPEND="
	virtual/pkgconfig
"

src_prepare() {
	# plain install rules: add_qmlplugin comes from cmake-extras of UBports,
	# and the type dump is only read by QML editors
	sed -i -e '/^find_package(QmlPlugins/,/^)/d' -e '/^add_qmlplugin(/,$d' GSettings/CMakeLists.txt || die
	cat >> GSettings/CMakeLists.txt <<-EOF || die
		install(TARGETS GSettingsQmlPlugin DESTINATION \${QML_PLUGIN_DIR})
		install(FILES qmldir DESTINATION \${QML_PLUGIN_DIR})
	EOF
	cmake_src_prepare
}

src_configure() {
	local mycmakeargs=(
		-DBUILD_TESTING=OFF
		-DENABLE_QT6=ON
		-DENABLE_WERROR=OFF
	)
	cmake_src_configure
}
