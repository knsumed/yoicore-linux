# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

COMMIT="94c2977eda06f230aafa9628fcd869123f01896b"

DESCRIPTION="Framework of plugins and themes for Bash"
HOMEPAGE="https://github.com/ohmybash/oh-my-bash"
SRC_URI="https://github.com/ohmybash/oh-my-bash/archive/${COMMIT}.tar.gz -> ${P}.gh.tar.gz"
S="${WORKDIR}/oh-my-bash-${COMMIT}"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	app-shells/bash
	dev-vcs/git
"

src_install() {
	insinto /usr/share/oh-my-bash
	doins -r aliases completions custom lib oh-my-bash.sh plugins templates themes tools
	einstalldocs
}

pkg_postinst() {
	elog "Copy /usr/share/oh-my-bash/templates/bashrc.osh-template to ~/.bashrc and set"
	elog "  OSH=/usr/share/oh-my-bash and OSH_CACHE_DIR=~/.cache/oh-my-bash there."
}
