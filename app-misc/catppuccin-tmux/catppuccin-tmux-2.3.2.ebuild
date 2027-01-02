# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="Catppuccin theme for tmux"
HOMEPAGE="https://github.com/catppuccin/tmux"
SRC_URI="https://github.com/catppuccin/tmux/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz"
S="${WORKDIR}/tmux-${PV}"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	app-misc/tmux
"

src_install() {
	insinto /usr/share/tmux-plugins/catppuccin-tmux
	doins -r catppuccin.tmux *.conf status themes utils
	find "${ED}"/usr/share/tmux-plugins \( -name "*.sh" -o -name "*.tmux" -o -name "*.exp" -o -name "*.py" \) -exec chmod +x {} + || die
	einstalldocs
}

pkg_postinst() {
	elog "Add this line to ~/.tmux.conf:"
	elog "  run-shell /usr/share/tmux-plugins/catppuccin-tmux/catppuccin.tmux"
}
