# Copyright 1999-2025 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DIST_AUTHOR=KAZEBURO
DIST_VERSION=0.12
inherit perl-module

DESCRIPTION="Cookie string generator / parser"

SLOT="0"
KEYWORDS="amd64"
IUSE="+xs"

RDEPEND="
	dev-perl/URI
	xs? ( >=dev-perl/Cookie-Baker-XS-0.110.0 )
"
BDEPEND="
	${RDEPEND}
	>=dev-perl/Module-Build-Tiny-0.35.0
	test? (
		dev-perl/Test-Time
	)
"
