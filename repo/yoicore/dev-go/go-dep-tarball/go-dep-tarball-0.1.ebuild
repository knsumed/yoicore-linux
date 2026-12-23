# Copyright 2024 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="script to package go dependencies"
HOMEPAGE="https://wiki.gentoo.org/wiki/No_homepage"

S="${WORKDIR}"

LICENSE="BSD"
SLOT="0"
KEYWORDS="amd64"

src_install() {
	newbin "${FILESDIR}/go-dep-tarball-${PV}" go-dep-tarball
}
