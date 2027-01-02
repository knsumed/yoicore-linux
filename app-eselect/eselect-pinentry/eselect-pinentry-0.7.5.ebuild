# Copyright 1999-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="Manage /usr/bin/pinentry symlink"
HOMEPAGE="https://wiki.gentoo.org/wiki/Project:Eselect"
S="${WORKDIR}"

LICENSE="GPL-2"
SLOT="0"
KEYWORDS="amd64"

RDEPEND=">=app-eselect/eselect-lib-bin-symlink-0.1.1"

src_install() {
	insinto /usr/share/eselect/modules
	newins "${FILESDIR}"/pinentry.eselect-${PV} pinentry.eselect
}
