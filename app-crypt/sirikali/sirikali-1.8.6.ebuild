# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit cmake xdg

DESCRIPTION="Qt interface for CryFS, gocryptfs, EncFS, SSHFS and other encrypted folders"
HOMEPAGE="https://mhogomchungu.github.io/sirikali/"
SRC_URI="
	https://github.com/mhogomchungu/sirikali/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz
"

LICENSE="GPL-2+ GPL-3+"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	app-crypt/libsecret
	dev-libs/libgcrypt:=
	dev-libs/libpwquality
	dev-qt/qtbase:6[dbus,gui,network,widgets]
"
RDEPEND="
	${DEPEND}
	sys-auth/polkit
"
BDEPEND="
	virtual/pkgconfig
"

src_configure() {
	local mycmakeargs=(
		-DBUILD_WITH_QT6=ON
	)
	cmake_src_configure
}
