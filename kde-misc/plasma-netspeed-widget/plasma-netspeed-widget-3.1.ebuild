# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

KFMIN=6.0.0
QTMIN=6.6.0

inherit ecm

DESCRIPTION="Plasma widget that shows the network speed"
HOMEPAGE="https://github.com/dfaust/plasma-applet-netspeed-widget"
SRC_URI="https://github.com/dfaust/plasma-applet-netspeed-widget/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz"
S="${WORKDIR}/plasma-applet-netspeed-widget-${PV}"

LICENSE="GPL-2"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	kde-plasma/libplasma:6
"
RDEPEND="${DEPEND}
	kde-plasma/ksystemstats:6
	kde-plasma/plasma-workspace:6
"
