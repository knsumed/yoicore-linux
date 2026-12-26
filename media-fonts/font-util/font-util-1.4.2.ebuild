# Copyright 2005-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

XORG_PACKAGE_NAME="util"
inherit xorg-3

DESCRIPTION="X.Org font utilities"
KEYWORDS="amd64"

XORG_CONFIGURE_OPTIONS=(
	--with-fontrootdir="${EPREFIX}"/usr/share/fonts
	--with-mapdir="${EPREFIX}"/usr/share/fonts/util
)
