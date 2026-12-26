# Copyright 1999-2025 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DIST_AUTHOR=JSTOWE
DIST_VERSION=2.38
DIST_EXAMPLES=("example/*")
inherit perl-module

DESCRIPTION="Change terminal modes, and perform non-blocking reads"

SLOT="0"
KEYWORDS="amd64"

BDEPEND="
	>=virtual/perl-ExtUtils-MakeMaker-6.580.0
"

PATCHES=(
	"${FILESDIR}"/${P}-configure-clang16.patch
)
