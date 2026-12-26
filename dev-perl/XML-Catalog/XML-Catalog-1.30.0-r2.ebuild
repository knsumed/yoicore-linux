# Copyright 1999-2025 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DIST_AUTHOR=JFEARN
DIST_VERSION=1.03
inherit perl-module

DESCRIPTION="Resolve public identifiers and remap system identifiers"

SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	dev-perl/XML-Parser
	>=dev-perl/libwww-perl-5.48
"
BDEPEND="${RDEPEND}
	dev-perl/Module-Build
"
