# Copyright 1999-2025 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DIST_AUTHOR=AMBS
DIST_VERSION=0.09

inherit perl-module

DESCRIPTION="Tool to build C libraries"

# https://rt.cpan.org/Ticket/Display.html?id=133195
LICENSE="|| ( Artistic GPL-1 )"
SLOT="0"
KEYWORDS="amd64"

BDEPEND="
	>=dev-perl/Module-Build-0.420.0
"

PERL_RM_FILES=(
	"t/pod.t"
	"t/pod-coverage.t"
)
