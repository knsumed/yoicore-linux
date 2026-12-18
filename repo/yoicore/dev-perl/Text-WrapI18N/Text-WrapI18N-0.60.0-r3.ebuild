# Copyright 1999-2025 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DIST_AUTHOR=KUBOTA
DIST_VERSION=0.06
inherit perl-module

DESCRIPTION="Internationalized substitute of Text::Wrap"

SLOT="0"
KEYWORDS="amd64"

RDEPEND="dev-perl/Text-CharWidth"
BDEPEND="${RDEPEND}"

PATCHES=( "${FILESDIR}"/${PN}-fix-endless-loop.patch )
