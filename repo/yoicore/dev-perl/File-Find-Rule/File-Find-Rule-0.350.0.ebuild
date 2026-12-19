# Copyright 1999-2025 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DIST_AUTHOR=RCLAMP
DIST_VERSION=0.35
inherit perl-module

DESCRIPTION="Alternative interface to File::Find"

SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	dev-perl/Number-Compare
	>=dev-perl/Text-Glob-0.70.0
"
BDEPEND="${RDEPEND}"
