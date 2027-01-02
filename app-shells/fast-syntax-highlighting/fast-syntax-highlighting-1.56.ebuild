# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="Feature-rich syntax highlighting for zsh"
HOMEPAGE="https://github.com/zdharma-continuum/fast-syntax-highlighting"
SRC_URI="https://github.com/zdharma-continuum/fast-syntax-highlighting/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz"

LICENSE="BSD"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	app-shells/zsh
"

src_install() {
	insinto /usr/share/zsh/plugins/fast-syntax-highlighting
	doins -r fast-* _fast-theme share test themes *chroma
	einstalldocs
}
