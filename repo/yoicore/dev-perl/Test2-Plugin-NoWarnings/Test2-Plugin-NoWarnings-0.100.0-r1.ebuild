# Copyright 1999-2025 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DIST_AUTHOR=DROLSKY
DIST_VERSION=0.10
inherit perl-module

DESCRIPTION="Fail if tests warn"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	virtual/perl-Carp
	>=virtual/perl-Test-Simple-1.302.167
	virtual/perl-parent
"
BDEPEND="
	${RDEPEND}
	virtual/perl-ExtUtils-MakeMaker
	test? (
		virtual/perl-File-Spec
		dev-perl/IPC-Run3
		dev-perl/Module-Pluggable
		virtual/perl-Test2-Suite
	)
"
