# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="Manage several Node.js versions per user"
HOMEPAGE="https://github.com/nvm-sh/nvm"
SRC_URI="https://github.com/nvm-sh/nvm/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	net-misc/curl
"

src_compile() { :; }

src_install() {
	insinto /usr/share/nvm
	doins nvm.sh bash_completion
	exeinto /usr/share/nvm
	doexe nvm-exec
	einstalldocs
}

pkg_postinst() {
	elog "Add to your shell profile: source /usr/share/nvm/nvm.sh"
}
