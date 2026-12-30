# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="git gui and gitk: windows to commit and to read the history"
HOMEPAGE="https://www.git-scm.com/"
SRC_URI="https://www.kernel.org/pub/software/scm/git/git-${PV}.tar.xz"
S="${WORKDIR}/git-${PV}"

LICENSE="GPL-2+"
SLOT="0"
KEYWORDS="amd64"

# yoiCore: a package of its own, so that git does not bring Tk to a console system.
RDEPEND="
	dev-lang/tk
	dev-vcs/git[-tk]
"
BDEPEND="
	dev-lang/tcl
	sys-devel/gettext
"

git_emake() {
	local d
	for d in git-gui gitk-git; do
		emake -C "${d}" V=1 prefix="${EPREFIX}/usr" sharedir="${EPREFIX}/usr/share" \
			gitexecdir="${EPREFIX}/usr/libexec/git-core" "$@"
	done
}

src_compile() {
	git_emake
}

# The manual pages are in dev-vcs/git.
src_install() {
	git_emake DESTDIR="${D}" install
	dodoc git-gui/README.md gitk-git/README.md
}
