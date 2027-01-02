# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

COMMIT="d1af77988081dae496fa4a1f5e5e6bc9ef66767f"

DESCRIPTION="Select and copy text of tmux with fzf"
HOMEPAGE="https://github.com/laktak/extrakto"
SRC_URI="https://github.com/laktak/extrakto/archive/${COMMIT}.tar.gz -> ${P}.gh.tar.gz"
S="${WORKDIR}/extrakto-${COMMIT}"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	app-misc/tmux
	app-shells/fzf
	dev-lang/python
"

src_install() {
	insinto /usr/share/tmux-plugins/extrakto
	doins -r *.py extrakto.conf extrakto.tmux HELP.md scripts
	find "${ED}"/usr/share/tmux-plugins \( -name "*.sh" -o -name "*.tmux" -o -name "*.exp" -o -name "*.py" \) -exec chmod +x {} + || die
	einstalldocs
}

pkg_postinst() {
	elog "Add this line to ~/.tmux.conf:"
	elog "  run-shell /usr/share/tmux-plugins/extrakto/extrakto.tmux"
}
