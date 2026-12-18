# Copyright 1999-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DIST_AUTHOR=HMBRAND
DIST_A_EXT=tgz
DIST_VERSION=1.65
DIST_EXAMPLES=("examples/*")
inherit perl-module

DESCRIPTION="Comma-separated values manipulation routines"

SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	>=virtual/perl-Encode-3.240.0
"
BDEPEND="
	${RDEPEND}
"

PERL_RM_FILES=( "t/00_pod.t" "t/01_pod.t" )
