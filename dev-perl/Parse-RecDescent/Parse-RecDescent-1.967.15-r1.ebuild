# Copyright 1999-2025 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DIST_AUTHOR=JTBRAUN
DIST_VERSION=1.967015
DIST_EXAMPLES=( 'demo/*' )
inherit perl-module

DESCRIPTION="Generate Recursive-Descent Parsers"

SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	>=virtual/perl-Text-Balanced-1.950.0
"
BDEPEND="${RDEPEND}
	dev-perl/Module-Build
	test? (
		virtual/perl-Test-Simple
		dev-perl/Test-Warn
	)
"

PERL_RM_FILES=( "t/pod.t" )

src_install() {
	perl-module_src_install
	docinto html/
	dodoc -r tutorial
}
