# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="Highly configurable tool that simulates some Application Layer Denial of Service (DoS) attacks"
HOMEPAGE="https://github.com/shekyan/slowhttptest"
SRC_URI="
	https://github.com/shekyan/slowhttptest/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
"

LICENSE="Apache-2.0"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	dev-libs/openssl:=
"
RDEPEND="${DEPEND}"
