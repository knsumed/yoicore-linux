# Copyright 1999-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

XORG_MODULE=data/
inherit xorg-meson

DESCRIPTION="X.Org bitmaps data"
KEYWORDS="amd64"

# there is nothing to compile for this package, all its contents are produced by
# meson configure. the only meson job that matters is meson install.
src_compile() { true; }
