# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="Plugin manager for tmux"
HOMEPAGE="https://github.com/tmux-plugins/tpm"
SRC_URI="https://github.com/tmux-plugins/tpm/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz"
S="${WORKDIR}/tpm-${PV}"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	app-misc/tmux
	dev-vcs/git
"

src_install() {
	insinto /usr/share/tmux-plugin-manager
	doins -r bin bindings scripts tpm
	fperms -R a+rX /usr/share/tmux-plugin-manager
	chmod +x "${ED}"/usr/share/tmux-plugin-manager/{tpm,bin/*,bindings/*,scripts/*.sh} || die
	einstalldocs
}
