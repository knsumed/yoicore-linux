# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="Replace the zsh completion menu by fzf"
HOMEPAGE="https://github.com/Aloxaf/fzf-tab"
SRC_URI="https://github.com/Aloxaf/fzf-tab/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	app-shells/fzf
	app-shells/zsh
"

src_install() {
	insinto /usr/share/zsh/plugins/fzf-tab
	doins -r fzf-tab.plugin.zsh fzf-tab.zsh lib
	einstalldocs
}
