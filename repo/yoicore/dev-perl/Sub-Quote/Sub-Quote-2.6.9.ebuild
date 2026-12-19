# Copyright 1999-2025 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DIST_AUTHOR=HAARG
DIST_VERSION=2.006009
inherit perl-module

DESCRIPTION="Efficient generation of subroutines via string eval"

SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	!<dev-perl/Moo-2.3.0
"
BDEPEND="${RDEPEND}"
