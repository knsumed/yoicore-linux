# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="Statistics of a Git repository"
HOMEPAGE="https://github.com/git-quick-stats/git-quick-stats"
SRC_URI="https://github.com/git-quick-stats/git-quick-stats/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	app-shells/bash
	dev-vcs/git
"

src_compile() { :; }

src_install() {
	dobin git-quick-stats
	doman git-quick-stats.1
	einstalldocs
}
