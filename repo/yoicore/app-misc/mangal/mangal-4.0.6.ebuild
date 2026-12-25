# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit go-module shell-completion

DESCRIPTION="Manga browser and downloader for the terminal"
HOMEPAGE="https://github.com/metafates/mangal"
SRC_URI="
	https://github.com/metafates/mangal/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

BDEPEND="
	>=dev-lang/go-1.18
"

src_compile() {
	ego build -o mangal
}

src_install() {
	dobin mangal
	newbashcomp completions/mangal.bash mangal
	newzshcomp completions/mangal.zsh _mangal
	dofishcomp completions/mangal.fish
	einstalldocs
}
