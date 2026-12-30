# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

# Program of the theme that reads the state of Git, as named in gitstatus/install.info
GITSTATUS_PV="1.5.4"
DESCRIPTION="Fast and configurable prompt theme for zsh"
HOMEPAGE="https://github.com/romkatv/powerlevel10k"
SRC_URI="
	https://github.com/romkatv/powerlevel10k/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
	https://github.com/romkatv/gitstatus/releases/download/v${GITSTATUS_PV}/gitstatusd-linux-x86_64.tar.gz
		-> gitstatusd-${GITSTATUS_PV}-linux-x86_64.tar.gz
"
S="${WORKDIR}/powerlevel10k-${PV}"

LICENSE="MIT GPL-3"
SLOT="0"
KEYWORDS="-* amd64"
RESTRICT="strip"

RDEPEND="app-shells/zsh"

QA_PREBUILT="usr/share/zsh/themes/powerlevel10k/gitstatus/usrbin/*"

src_prepare() {
	default

	# Otherwise it would be downloaded at the first start
	grep -q "gitstatusd-.*version=\"v${GITSTATUS_PV}\"" gitstatus/install.info || die
	mv "${WORKDIR}"/gitstatusd-linux-x86_64 gitstatus/usrbin/ || die
}

src_compile() { :; }

src_install() {
	insinto /usr/share/zsh/themes/powerlevel10k
	doins -r config gitstatus internal *.zsh-theme prompt_powerlevel*_setup
	fperms +x /usr/share/zsh/themes/powerlevel10k/gitstatus/{install,usrbin/gitstatusd-linux-x86_64}
	dodoc README.md font.md
}

pkg_postinst() {
	elog "To use the theme, add this line to ~/.zshrc:"
	elog "  source /usr/share/zsh/themes/powerlevel10k/powerlevel10k.zsh-theme"
	elog "A font with symbols: media-fonts/nerdfonts"
}
