# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="Copy from tmux to the system clipboard"
HOMEPAGE="https://github.com/tmux-plugins/tmux-yank"
SRC_URI="https://github.com/tmux-plugins/tmux-yank/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	app-misc/tmux
	|| ( gui-apps/wl-clipboard x11-misc/xclip x11-misc/xsel )
"

src_install() {
	insinto /usr/share/tmux-plugins/tmux-yank
	doins -r scripts yank.tmux
	find "${ED}"/usr/share/tmux-plugins \( -name "*.sh" -o -name "*.tmux" -o -name "*.exp" -o -name "*.py" \) -exec chmod +x {} + || die
	einstalldocs
}

pkg_postinst() {
	elog "Add this line to ~/.tmux.conf:"
	elog "  run-shell /usr/share/tmux-plugins/tmux-yank/yank.tmux"
}
