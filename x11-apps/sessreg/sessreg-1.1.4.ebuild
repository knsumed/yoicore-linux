# Copyright 1999-2025 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit xorg-meson

DESCRIPTION="manage utmp/wtmp entries for non-init clients"

KEYWORDS="amd64"

DEPEND="x11-base/xorg-proto"
# RDEPEND=""
