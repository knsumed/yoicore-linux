# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="preexec and precmd functions of zsh for bash"
HOMEPAGE="https://github.com/rcaloras/bash-preexec"
SRC_URI="https://github.com/rcaloras/bash-preexec/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	app-shells/bash
"

src_install() {
	insinto /usr/share/bash-preexec
	doins bash-preexec.sh
	einstalldocs
}
