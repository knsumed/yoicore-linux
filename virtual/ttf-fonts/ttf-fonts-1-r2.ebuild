# Copyright 1999-2025 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="Virtual for Serif/Sans/Monospace font packages"

SLOT="0"
KEYWORDS="amd64"

RDEPEND="|| (
		media-fonts/liberation-fonts
		media-fonts/dejavu
		media-fonts/croscorefonts
		media-fonts/droid
		media-fonts/freefont
		media-fonts/corefonts
	)"
