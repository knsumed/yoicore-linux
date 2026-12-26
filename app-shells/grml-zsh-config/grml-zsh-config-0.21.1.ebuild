# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="Configuration of zsh used by the grml live system"
HOMEPAGE="https://github.com/grml/grml-etc-core"
SRC_URI="https://github.com/grml/grml-etc-core/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz"
S="${WORKDIR}/grml-etc-core-${PV}"

LICENSE="GPL-2"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	app-shells/zsh
"

src_compile() { :; }

src_install() {
	# yoiCore: an example to source, /etc/zsh stays the one of the zsh package.
	insinto /usr/share/grml-zsh-config
	newins etc/zsh/zshrc zshrc
	newins etc/skel/.zshrc zshrc.local
	einstalldocs
}

pkg_postinst() {
	elog "Add to ~/.zshrc: source /usr/share/grml-zsh-config/zshrc"
}
