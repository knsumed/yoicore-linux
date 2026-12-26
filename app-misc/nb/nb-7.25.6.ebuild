# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit shell-completion

DESCRIPTION="Notes, bookmarks and archives in plain text files under Git"
HOMEPAGE="https://github.com/xwmx/nb"
SRC_URI="https://github.com/xwmx/nb/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz"

LICENSE="AGPL-3"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	app-shells/bash
	dev-vcs/git
	sys-apps/ripgrep
"

src_compile() { :; }

src_install() {
	dobin nb bin/{bookmark,notes}
	newbashcomp etc/nb-completion.bash nb
	newfishcomp etc/nb-completion.fish nb.fish
	newzshcomp etc/nb-completion.zsh _nb
	einstalldocs
}
