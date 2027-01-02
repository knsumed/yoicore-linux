# Copyright 1999-2025 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DIST_AUTHOR=TODDR
DIST_VERSION=1.36
inherit perl-module toolchain-funcs

DESCRIPTION="Fast, lightweight YAML loader and dumper"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

src_configure() {
	# bug #943898
	export CC="$(tc-getCC) -std=gnu17"

	perl-module_src_configure
}
