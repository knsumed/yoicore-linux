# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="Configuration framework and plugin manager for Zsh"
HOMEPAGE="https://github.com/zimfw/zimfw"
SRC_URI="https://github.com/zimfw/zimfw/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	app-shells/zsh
	|| ( net-misc/curl net-misc/wget )
"

src_compile() { :; }

src_install() {
	insinto /usr/share/zimfw
	doins -r zimfw.zsh src/templates
	einstalldocs
}

pkg_postinst() {
	elog "The templates of ~/.zshrc and ~/.zimrc are in /usr/share/zimfw/templates."
}
