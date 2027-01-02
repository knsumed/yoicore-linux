# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="Better Vi mode for Zsh"
HOMEPAGE="https://github.com/jeffreytse/zsh-vi-mode"
SRC_URI="https://github.com/jeffreytse/zsh-vi-mode/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	app-shells/zsh
"

src_compile() { :; }

src_install() {
	insinto /usr/share/zsh-vi-mode
	doins -r zsh-vi-mode.zsh zsh-vi-mode.plugin.zsh
	einstalldocs
}

pkg_postinst() {
	elog "Add this line to your shell configuration:"
	elog "  source /usr/share/zsh-vi-mode/zsh-vi-mode.zsh"
}
