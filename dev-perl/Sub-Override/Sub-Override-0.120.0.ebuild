# Copyright 1999-2025 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DIST_AUTHOR=MVSJES
DIST_VERSION=0.12
inherit perl-module

DESCRIPTION="Perl extension for easily overriding subroutines"

SLOT="0"
KEYWORDS="amd64"

BDEPEND="
	test? (
		>=dev-perl/Test-Fatal-0.10.0
	)
"
