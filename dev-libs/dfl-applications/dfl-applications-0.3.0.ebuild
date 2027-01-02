# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit meson

DESCRIPTION="Qt application classes with a single instance"
HOMEPAGE="https://gitlab.com/desktop-frameworks/applications"
SRC_URI="https://gitlab.com/desktop-frameworks/applications/-/archive/v${PV}/applications-v${PV}.tar.gz -> ${P}.gl.tar.gz"
S="${WORKDIR}/applications-v${PV}"

LICENSE="GPL-3"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	dev-libs/dfl-ipc
	dev-qt/qtbase:6[gui,widgets]
"
RDEPEND="${DEPEND}"
BDEPEND="
	virtual/pkgconfig
"
