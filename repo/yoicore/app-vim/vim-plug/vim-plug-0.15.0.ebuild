# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit vim-plugin

DESCRIPTION="vim plugin: plugin manager that installs and updates in parallel"
HOMEPAGE="https://github.com/junegunn/vim-plug"
SRC_URI="https://github.com/junegunn/vim-plug/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz"
LICENSE="MIT"
KEYWORDS="amd64"

RDEPEND="dev-vcs/git"

VIM_PLUGIN_HELPFILES="plug-overview"

src_prepare() {
	default
	mkdir autoload || die
	mv plug.vim autoload/ || die
	rm -r test ./*.png || die
}
