# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="Programmable completion for the aliases of Bash"
HOMEPAGE="https://github.com/cykerway/complete-alias"
SRC_URI="https://github.com/cykerway/complete-alias/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz"

LICENSE="GPL-3"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	app-shells/bash-completion
"

src_install() {
	insinto /usr/share/complete-alias
	doins -r complete_alias
	einstalldocs
}

pkg_postinst() {
	elog "Add this line to your shell configuration:"
	elog "  source /usr/share/complete-alias/complete_alias"
}
