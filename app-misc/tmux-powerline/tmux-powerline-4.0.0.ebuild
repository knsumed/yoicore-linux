# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="Status line for tmux made of configurable segments"
HOMEPAGE="https://github.com/erikw/tmux-powerline"
SRC_URI="https://github.com/erikw/tmux-powerline/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz"

LICENSE="BSD"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	app-misc/tmux
"

src_install() {
	insinto /usr/share/tmux-plugins/tmux-powerline
	doins -r *.sh config lib main.tmux segments themes
	find "${ED}"/usr/share/tmux-plugins \( -name "*.sh" -o -name "*.tmux" -o -name "*.exp" -o -name "*.py" \) -exec chmod +x {} + || die
	einstalldocs
}

pkg_postinst() {
	elog "Add this line to ~/.tmux.conf:"
	elog "  run-shell /usr/share/tmux-plugins/tmux-powerline/main.tmux"
}
