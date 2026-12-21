# Copyright 1999-2025 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DIST_AUTHOR=SBECK
DIST_VERSION=3.85
inherit perl-module

DESCRIPTION="Distribution of Perl modules to handle locale codes"

SLOT="0"
KEYWORDS="amd64"

BDEPEND="
	test? (
		>=dev-perl/Test-Inter-1.90.0
	)
"
