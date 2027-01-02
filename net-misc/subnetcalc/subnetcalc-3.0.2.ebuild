# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit cmake

DESCRIPTION="Calculator for IPv4 and IPv6 subnets"
HOMEPAGE="https://github.com/dreibh/subnetcalc"
SRC_URI="https://github.com/dreibh/subnetcalc/archive/refs/tags/subnetcalc-${PV}.tar.gz -> ${P}.gh.tar.gz"
S="${WORKDIR}/subnetcalc-subnetcalc-${PV}"

LICENSE="GPL-3"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	dev-libs/libmaxminddb:=
"
RDEPEND="${DEPEND}"
BDEPEND="
	sys-devel/gettext
"
