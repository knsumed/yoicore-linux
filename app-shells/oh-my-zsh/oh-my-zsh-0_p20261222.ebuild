# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

COMMIT="85eb471f60886ff4344dc7ede65b247640ccb287"

DESCRIPTION="Framework of plugins and themes for Zsh"
HOMEPAGE="https://github.com/ohmyzsh/ohmyzsh"
SRC_URI="https://github.com/ohmyzsh/ohmyzsh/archive/${COMMIT}.tar.gz -> ${P}.gh.tar.gz"
S="${WORKDIR}/ohmyzsh-${COMMIT}"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	app-shells/zsh
	dev-vcs/git
"

src_install() {
	insinto /usr/share/oh-my-zsh
	doins -r custom lib oh-my-zsh.sh plugins templates themes tools
	einstalldocs
}

pkg_postinst() {
	elog "Copy /usr/share/oh-my-zsh/templates/zshrc.zsh-template to ~/.zshrc and set"
	elog "  ZSH=/usr/share/oh-my-zsh and ZSH_CACHE_DIR=~/.cache/oh-my-zsh there."
}
