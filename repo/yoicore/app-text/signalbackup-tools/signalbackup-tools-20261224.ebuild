# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit cmake

DESCRIPTION="Work with the backup files of Signal"
HOMEPAGE="https://github.com/bepaald/signalbackup-tools"
SRC_URI="https://github.com/bepaald/signalbackup-tools/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz"

LICENSE="GPL-3"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	dev-db/sqlite:3
	dev-libs/openssl:=
	sys-apps/dbus
	virtual/zlib:=
"
RDEPEND="${DEPEND}"
BDEPEND="
	virtual/pkgconfig
"

src_install() {
	dobin "${BUILD_DIR}"/signalbackup-tools
	einstalldocs
}
