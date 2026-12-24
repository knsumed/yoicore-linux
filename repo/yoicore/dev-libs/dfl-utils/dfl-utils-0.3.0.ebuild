# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit meson

DESCRIPTION="Small helpers for Qt programs"
HOMEPAGE="https://gitlab.com/desktop-frameworks/utils"
SRC_URI="https://gitlab.com/desktop-frameworks/utils/-/archive/v${PV}/utils-v${PV}.tar.gz -> ${P}.gl.tar.gz"
S="${WORKDIR}/utils-v${PV}"

LICENSE="GPL-3"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	dev-qt/qtbase:6
"
RDEPEND="${DEPEND}"
BDEPEND="
	virtual/pkgconfig
"
