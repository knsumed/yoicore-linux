# Copyright 1999-2025 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DIST_AUTHOR=KWILLIAMS
DIST_VERSION=0.12
inherit perl-module

DESCRIPTION="Bare-bones HTML parser, similar to HTML::Parser"

SLOT="0"
KEYWORDS="amd64"

RDEPEND=""
BDEPEND="${RDEPEND}
	>=dev-perl/Module-Build-0.280.0
"
