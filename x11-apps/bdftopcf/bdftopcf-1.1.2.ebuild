# Copyright 1999-2025 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit xorg-3

DESCRIPTION="X.Org bdftopcf application"
SRC_URI="https://xorg.freedesktop.org/archive/individual/util/${P}.tar.xz"

KEYWORDS="amd64"

DEPEND="x11-base/xorg-proto"
# RDEPEND=""
