# Copyright 1999-2025 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=7

DIST_AUTHOR=DAGOLDEN
DIST_VERSION=1.008
inherit perl-module

DESCRIPTION="Minimalist class construction"

SLOT="0"
KEYWORDS="amd64"
LICENSE="Apache-2.0"
IUSE="test minimal"
RESTRICT="!test? ( test )"

RDEPEND="
	virtual/perl-Carp
"
BDEPEND="${RDEPEND}
	>=virtual/perl-ExtUtils-MakeMaker-6.170.0
	test? (
		!minimal? (
			>=virtual/perl-CPAN-Meta-2.120.900
			dev-perl/Test-FailWarnings
		)
		virtual/perl-Exporter
		virtual/perl-File-Spec
		>=virtual/perl-Test-Simple-0.960.0
	)
"
