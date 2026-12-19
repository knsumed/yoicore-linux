# Copyright 1999-2025 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DIST_AUTHOR=GAAS
DIST_VERSION=2.13
inherit perl-module

DESCRIPTION="NIST SHA message digest algorithm"

SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	>=virtual/perl-Digest-1.0.0
"
BDEPEND="
	${DEPEND}
	virtual/perl-ExtUtils-MakeMaker
"
