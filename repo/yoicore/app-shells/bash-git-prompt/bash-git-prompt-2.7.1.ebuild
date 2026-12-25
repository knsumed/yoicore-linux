# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="Informative Git prompt for Bash"
HOMEPAGE="https://github.com/magicmonty/bash-git-prompt"
SRC_URI="https://github.com/magicmonty/bash-git-prompt/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz"

LICENSE="BSD-2"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	app-shells/bash
	dev-vcs/git
"

src_install() {
	insinto /usr/share/bash-git-prompt
	doins -r *.sh gitstatus.py themes
	einstalldocs
}

pkg_postinst() {
	elog "Add this line to your shell configuration:"
	elog "  source /usr/share/bash-git-prompt/gitprompt.sh"
}
