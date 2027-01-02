# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="Save tmux sessions continuously and restore them automatically"
HOMEPAGE="https://github.com/tmux-plugins/tmux-continuum"
SRC_URI="https://github.com/tmux-plugins/tmux-continuum/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	app-misc/tmux
	app-misc/tmux-resurrect
"

src_install() {
	insinto /usr/share/tmux-plugins/tmux-continuum
	doins -r continuum.tmux scripts
	find "${ED}"/usr/share/tmux-plugins \( -name "*.sh" -o -name "*.tmux" -o -name "*.exp" -o -name "*.py" \) -exec chmod +x {} + || die
	einstalldocs
}

pkg_postinst() {
	elog "Add this line to ~/.tmux.conf:"
	elog "  run-shell /usr/share/tmux-plugins/tmux-continuum/continuum.tmux"
}
