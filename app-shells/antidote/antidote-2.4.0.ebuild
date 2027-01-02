# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="Fast plugin manager for Zsh"
HOMEPAGE="https://github.com/mattmc3/antidote"
SRC_URI="https://github.com/mattmc3/antidote/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	app-shells/zsh
	dev-vcs/git
"

src_install() {
	insinto /usr/share/antidote
	doins -r antidote antidote.zsh functions
	einstalldocs
}

pkg_postinst() {
	elog "Add this line to your shell configuration:"
	elog "  source /usr/share/antidote/antidote.zsh"
}
