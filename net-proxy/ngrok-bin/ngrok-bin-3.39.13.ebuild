# Copyright 1999-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="ngrok is a reverse proxy, firewall, and API gateway"
HOMEPAGE="https://ngrok.com"
# Each supported arch should get their own bins
# The versioned archive: ngrok-v3-stable-* is replaced at every release.
SRC_URI="https://bin.equinox.io/a/h2cqbjsNLj7/ngrok-v3-${PV}-linux-amd64.tar.gz -> ${P}-amd64.tar.gz"
S="${WORKDIR}/"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

RESTRICT="mirror strip"
QA_PREBUILT="*"

src_compile() {
	:
}

src_install() {
	dobin ngrok
}
