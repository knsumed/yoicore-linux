# Copyright 1999-2025 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DIST_AUTHOR=NI-S
DIST_VERSION=0.03
inherit perl-module

DESCRIPTION="Utility for looking for perl objects that are not reclaimed"

SLOT="0"
KEYWORDS="amd64"

src_compile() {
	mymake=(
		"OPTIMIZE=${CFLAGS}"
	)
	perl-module_src_compile
}
