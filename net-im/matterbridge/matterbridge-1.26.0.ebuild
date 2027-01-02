# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit go-module

DESCRIPTION="Multi-protocols (IRC/XMPP/Mattermost/Slack/Matrix/etc) bridge"
HOMEPAGE="https://github.com/42wim/matterbridge"

SRC_URI="
	https://github.com/42wim/matterbridge/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
"

LICENSE="Apache-2.0 GPL-3"
# Dependent module licenses
LICENSE+=" AGPL-3 BSD BSD-2 ISC MIT MPL-2.0"
SLOT="0"
KEYWORDS="amd64"

BDEPEND="
	>=dev-lang/go-1.18
"

src_compile() {
	mkdir -p "${S}"/bin || die
	ego build -o "${S}"/bin/${PN} .
}

src_install() {
	dobin bin/*
	einstalldocs
}
