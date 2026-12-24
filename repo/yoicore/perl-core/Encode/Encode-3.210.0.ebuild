# Copyright 1999-2025 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=7

DIST_AUTHOR=DANKOGAI
DIST_VERSION=3.21
inherit perl-module

DESCRIPTION="Character encodings in Perl"

SLOT="0"
KEYWORDS="amd64"

PATCHES=(
	"${FILESDIR}"/gentoo_enc2xs.diff
)
