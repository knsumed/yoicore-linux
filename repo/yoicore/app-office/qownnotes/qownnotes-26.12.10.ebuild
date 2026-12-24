# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit cmake xdg

DESCRIPTION="Markdown note taking with plain text files and Nextcloud integration"
HOMEPAGE="https://www.qownnotes.org"
SRC_URI="
	https://github.com/pbek/QOwnNotes/releases/download/v${PV}/qownnotes-${PV}.tar.xz
"

LICENSE="GPL-2"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	app-crypt/libsecret
	dev-qt/qtbase:6[concurrent,cups,dbus,gui,network,sql,sqlite,widgets,xml]
	dev-qt/qtdeclarative:6
	dev-qt/qtsvg:6
	dev-qt/qtwebsockets:6
"
RDEPEND="${DEPEND}"
BDEPEND="
	dev-qt/qttools:6[linguist]
	virtual/pkgconfig
"

src_configure() {
	local mycmakeargs=(
		-DBUILD_TESTING=OFF
		-DQON_KDE_INTEGRATION=OFF
		-DQON_QT6_BUILD=ON
	)
	cmake_src_configure
}
