# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit multilib-build

DESCRIPTION="Virtual for dev-libs/libpcre2 internals"

SLOT="0/${PV}"
KEYWORDS="amd64"
IUSE="static-libs"

RDEPEND="~dev-libs/libpcre2-${PV}[${MULTILIB_USEDEP},static-libs?]"
