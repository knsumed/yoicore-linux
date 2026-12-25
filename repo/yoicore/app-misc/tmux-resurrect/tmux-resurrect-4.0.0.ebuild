# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="Save and restore tmux sessions across restarts"
HOMEPAGE="https://github.com/tmux-plugins/tmux-resurrect"
SRC_URI="https://github.com/tmux-plugins/tmux-resurrect/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	app-misc/tmux
"

src_install() {
	insinto /usr/share/tmux-plugins/tmux-resurrect
	doins -r resurrect.tmux save_command_strategies scripts strategies
	find "${ED}"/usr/share/tmux-plugins \( -name "*.sh" -o -name "*.tmux" -o -name "*.exp" -o -name "*.py" \) -exec chmod +x {} + || die
	einstalldocs
}

pkg_postinst() {
	elog "Add this line to ~/.tmux.conf:"
	elog "  run-shell /usr/share/tmux-plugins/tmux-resurrect/resurrect.tmux"
}
