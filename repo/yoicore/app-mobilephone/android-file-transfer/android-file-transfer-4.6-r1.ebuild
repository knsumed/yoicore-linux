# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit cmake xdg

DESCRIPTION="Android MTP client with minimalistic UI"
HOMEPAGE="https://whoozle.github.io/android-file-transfer-linux"
SRC_URI="
	https://github.com/whoozle/android-file-transfer-linux/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
"
S="${WORKDIR}/android-file-transfer-linux-${PV}"

LICENSE="LGPL-2.1+"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	dev-qt/qtbase:6[gui,widgets]
	dev-util/android-udev-rules
	media-libs/taglib
	sys-apps/file
	sys-fs/fuse:3
"
RDEPEND="${DEPEND}"
BDEPEND="
	dev-qt/qttools:6[linguist]
	virtual/pkgconfig
"

src_configure() {
	# yoiCore: the Python module would land in /usr itself
	local mycmakeargs=( -DBUILD_PYTHON=OFF )
	cmake_src_configure
}
