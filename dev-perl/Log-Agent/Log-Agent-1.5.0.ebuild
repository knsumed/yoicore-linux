# Copyright 1999-2025 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DIST_AUTHOR=MROGASKI
DIST_VERSION=1.005
inherit perl-module

DESCRIPTION="General logging framework"

LICENSE="Artistic-2"
SLOT="0"
KEYWORDS="amd64"

# errors out when running in parallel
DIST_TEST=do
