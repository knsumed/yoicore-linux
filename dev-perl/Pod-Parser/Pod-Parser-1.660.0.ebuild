# Copyright 1999-2025 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DIST_AUTHOR=MAREKR
DIST_VERSION=1.66
inherit perl-module

DESCRIPTION="POD filters and translators"

SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	virtual/perl-File-Spec
"
BDEPEND="
	${RDEPEND}
	virtual/perl-ExtUtils-MakeMaker
	test? (
		virtual/perl-Test-Simple
	)
"
