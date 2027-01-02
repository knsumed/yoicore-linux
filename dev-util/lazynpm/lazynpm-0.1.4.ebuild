# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit go-module

DESCRIPTION="Terminal interface for npm"
HOMEPAGE="https://github.com/jesseduffield/lazynpm"
SRC_URI="
	https://github.com/jesseduffield/lazynpm/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	net-libs/nodejs
"
BDEPEND="
	>=dev-lang/go-1.14
"

src_compile() {
	ego build -o lazynpm -ldflags "-X main.version=${PV}"
}

src_install() {
	dobin lazynpm
	einstalldocs
}
