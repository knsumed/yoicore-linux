# Copyright 1999-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

# Packages sharing a common release tarball:
# app-admin/eselect
# app-emacs/eselect-mode
# Please bump and mark them stable together!

inherit bash-completion-r1

DESCRIPTION="Multi-purpose configuration and management tool"
HOMEPAGE="https://wiki.gentoo.org/wiki/Project:Eselect"
SRC_URI="https://distfiles.gentoo.org/pub/proj/eselect/${P}.tar.xz"

LICENSE="GPL-2+ || ( GPL-2+ CC-BY-SA-4.0 )"
SLOT="0"
KEYWORDS="amd64"
IUSE="doc emacs vim-syntax"

# coreutils for realpath
DEPEND="
	sys-apps/coreutils
	sys-apps/sed"
RDEPEND="${DEPEND}
	sys-apps/file
	sys-libs/ncurses:0"
BDEPEND="doc? ( dev-python/docutils )"
PDEPEND="emacs? ( app-emacs/eselect-mode )
	vim-syntax? ( app-vim/eselect-syntax )"

src_prepare() {
	default
	# yoiCore: the engine of yoi is not in PATH (C101).
	sed -i -e '1a\
PATH+=:/usr/lib/yoi\
[[ -e /etc/portage/make.profile ]] || export PORTAGE_CONFIGROOT=/usr/share/yoicore/engine' bin/eselect.in || die
}

src_compile() {
	emake
	use doc && emake html
}

src_install() {
	emake DESTDIR="${D}" install
	newbashcomp misc/${PN}.bashcomp ${PN}
	dodoc AUTHORS ChangeLog NEWS README TODO doc/*.txt
	if use doc; then
		docinto html
		dodoc *.html doc/*.html doc/*.css
	fi

	# yoiCore: no news and no other profile to choose.
	rm "${ED}"/usr/share/eselect/modules/{news,profile}.eselect || die
}
