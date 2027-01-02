# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit meson

DESCRIPTION="Power and session control through elogind for Qt programs"
HOMEPAGE="https://gitlab.com/desktop-frameworks/login1"
SRC_URI="https://gitlab.com/desktop-frameworks/login1/-/archive/v${PV}/login1-v${PV}.tar.gz -> ${P}.gl.tar.gz"
S="${WORKDIR}/login1-v${PV}"

LICENSE="GPL-3"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	dev-qt/qtbase:6[dbus]
"
RDEPEND="${DEPEND}"
BDEPEND="
	virtual/pkgconfig
"
