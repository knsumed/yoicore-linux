# Copyright 1999-2025 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DIST_AUTHOR=BINGOS
DIST_VERSION=0.88
inherit perl-module

DESCRIPTION="Generic archive extracting mechanism"

SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	>=virtual/perl-File-Spec-0.820.0
"
BDEPEND="${RDEPEND}"
