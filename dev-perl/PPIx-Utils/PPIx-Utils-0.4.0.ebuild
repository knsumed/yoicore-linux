# Copyright 1999-2025 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DIST_AUTHOR=DBOOK
DIST_VERSION=0.004
inherit perl-module

DESCRIPTION="Utility functions for PPI"

SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	>=dev-perl/B-Keywords-1.90.0
	>=dev-perl/PPI-1.250.0
"
BDEPEND="
	${RDEPEND}
	test? (
		>=virtual/perl-Test-Simple-0.880.0
	)
"
