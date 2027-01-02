# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="Plugin manager for Zsh with parallel installation"
HOMEPAGE="https://github.com/zplug/zplug"
SRC_URI="https://github.com/zplug/zplug/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	app-shells/zsh
	dev-vcs/git
"

src_compile() { :; }

src_install() {
	insinto /usr/share/zplug
	doins -r autoload base bin init.zsh misc
	einstalldocs
}

pkg_postinst() {
	elog "Add these lines to ~/.zshrc:"
	elog "  export ZPLUG_HOME=~/.zplug"
	elog "  source /usr/share/zplug/init.zsh"
}
