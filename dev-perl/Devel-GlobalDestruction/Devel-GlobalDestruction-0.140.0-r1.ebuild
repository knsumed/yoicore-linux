# Copyright 1999-2025 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DIST_AUTHOR=HAARG
DIST_VERSION=0.14
inherit perl-module

DESCRIPTION='Returns the equivalent of ${^GLOBAL_PHASE} eq DESTRUCT for older perls'

SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	>=dev-perl/Sub-Exporter-Progressive-0.1.11
"
BDEPEND="${RDEPEND}
	virtual/perl-ExtUtils-MakeMaker
"
