# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit shell-completion

DESCRIPTION="Offline search engine for manual pages, Arch Wiki, Gentoo Wiki and other documentation"
HOMEPAGE="https://github.com/filiparag/wikiman"
SRC_URI="
	https://github.com/filiparag/wikiman/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz
"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	app-shells/fzf
	sys-apps/ripgrep
	sys-process/parallel
	virtual/man
	www-client/w3m
"
RDEPEND="${DEPEND}"
BDEPEND="
	dev-build/make
"

src_compile() { :; }

src_install() {
	emake -j1 prefix="${ED}" install
	rm -r "${ED}"/usr/share/{licenses,doc,man,fish} "${ED}/etc/bash_completion.d" || die
	newman wikiman.1.man wikiman.1
	newbashcomp completions/completions.bash wikiman
	newfishcomp completions/completions.fish wikiman.fish
	einstalldocs
}
