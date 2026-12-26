# Copyright 1999-2025 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8
DIST_AUTHOR=NWALSH
DIST_VERSION=1.06a

inherit perl-module

DESCRIPTION="A Perl 5 module for locating delimited substrings with proper nesting"
SLOT="0"
KEYWORDS="amd64"

S="${WORKDIR}/${DIST_P%%a}"
