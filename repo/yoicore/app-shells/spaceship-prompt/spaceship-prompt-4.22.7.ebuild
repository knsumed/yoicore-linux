# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="Minimal and customisable prompt for zsh"
HOMEPAGE="https://github.com/spaceship-prompt/spaceship-prompt"
SRC_URI="https://github.com/spaceship-prompt/spaceship-prompt/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	app-shells/zsh
"

src_compile() { :; }

src_test() { :; }

src_install() {
	insinto /usr/share/zsh/themes/spaceship-prompt
	doins -r async.zsh lib scripts sections spaceship.zsh spaceship.zsh-theme async prompt_spaceship_setup
	einstalldocs
}
