# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit go-module shell-completion

DESCRIPTION="Create and view interactive cheatsheets on the command line"
HOMEPAGE="https://github.com/cheat/cheat"

SRC_URI="
	https://github.com/cheat/cheat/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz
"

LICENSE="MIT"
# Dependent module licenses
LICENSE+=" Apache-2.0 BSD BSD-2 ISC MIT MPL-2.0"
SLOT="0"
KEYWORDS="amd64"

BDEPEND="
	>=dev-lang/go-1.26
"

src_compile() {
	mkdir bin || die
	ego build -o bin/ ./cmd/cheat
	local s
	for s in bash fish zsh; do
		bin/cheat --completion ${s} > cheat.${s} || die
	done
}

src_install() {
	dobin bin/*
	doman doc/cheat.1
	newbashcomp cheat.bash cheat
	dofishcomp cheat.fish
	newzshcomp cheat.zsh _cheat
	einstalldocs
}
