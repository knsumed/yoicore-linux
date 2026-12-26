# Copyright 1999-2025 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DIST_AUTHOR=MSISK
DIST_VERSION=1.18
inherit perl-module

DESCRIPTION="Extension for manipulating a table composed of HTML::Element style components"

SLOT="0"
KEYWORDS="amd64"

RDEPEND=">=dev-perl/HTML-Tree-3.01"
BDEPEND="${RDEPEND}"
