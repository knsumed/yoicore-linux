# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit go-module

DESCRIPTION="Slack client for the terminal"
HOMEPAGE="https://github.com/jpbruinsslot/slack-term"
SRC_URI="
	https://github.com/jpbruinsslot/slack-term/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

BDEPEND="
	>=dev-lang/go-1.12
"

src_compile() {
	ego build -o slack-term
}

src_install() {
	dobin slack-term
	einstalldocs
}
