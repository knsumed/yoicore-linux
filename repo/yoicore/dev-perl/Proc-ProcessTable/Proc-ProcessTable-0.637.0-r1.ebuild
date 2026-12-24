# Copyright 1999-2025 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DIST_AUTHOR=JWB
DIST_VERSION=0.637
DIST_EXAMPLES=( "contrib/*" )
inherit perl-module

DESCRIPTION="Unix process table information"

SLOT="0"
KEYWORDS="amd64"
IUSE="examples"

DEPEND="elibc_musl? ( sys-libs/obstack-standalone )"

PATCHES=( "${FILESDIR}"/Proc-ProcessTable-0.637-memory.patch )
