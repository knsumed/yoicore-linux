# Copyright 1999-2025 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DIST_AUTHOR=HAARG
DIST_VERSION=0.002010
inherit perl-module

DESCRIPTION="Skip tests when modules not available"

SLOT="0"
KEYWORDS="amd64"

BDEPEND="virtual/perl-ExtUtils-MakeMaker"
