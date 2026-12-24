# Copyright 1999-2025 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DIST_AUTHOR=ZEFRAM
DIST_VERSION=0.004
inherit perl-module

DESCRIPTION="Deconstructed Dynamic C Library Loading"

SLOT="0"
KEYWORDS="amd64"

BDEPEND="
	dev-perl/Module-Build
"
