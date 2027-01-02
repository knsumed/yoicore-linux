# Copyright 1999-2025 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DIST_AUTHOR=PLICEASE
DIST_VERSION=0.34
inherit perl-module

DESCRIPTION="Portably generate config for any shell"

SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	dev-perl/Shell-Guess
"
BDEPEND="${RDEPEND}
	virtual/perl-ExtUtils-MakeMaker
	test? (
		>=virtual/perl-Test2-Suite-0.0.60
		>=virtual/perl-Test-Simple-1.302.15
	)
"
