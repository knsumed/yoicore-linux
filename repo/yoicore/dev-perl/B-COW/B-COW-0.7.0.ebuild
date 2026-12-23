# Copyright 2020-2025 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DIST_AUTHOR=ATOOMIC
DIST_VERSION=0.007
DIST_EXAMPLES=("examples/*")
inherit perl-module

DESCRIPTION="Additional B helpers to check COW status"

SLOT="0"
KEYWORDS="amd64"

BDEPEND="
	virtual/perl-ExtUtils-MakeMaker
	test? (
		virtual/perl-File-Spec
		virtual/perl-Test-Simple
		virtual/perl-XSLoader
	)
"
