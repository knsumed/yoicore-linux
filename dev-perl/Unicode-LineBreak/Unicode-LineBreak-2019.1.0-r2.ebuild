# Copyright 1999-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DIST_AUTHOR=NEZUMI
DIST_VERSION=2019.001

inherit perl-module

DESCRIPTION="UAX #14 Unicode Line Breaking Algorithm"

SLOT="0"
KEYWORDS="amd64"

RDEPEND="dev-perl/MIME-Charset"
DEPEND="${RDEPEND}"
PERL_RM_FILES=("t/pod.t")
PATCHES=( "${FILESDIR}"/${PN}-2019.1.0-which.patch )
