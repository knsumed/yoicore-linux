# Copyright 1999-2025 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

# font eclass is inherited directly, since this package is a special case that
# would greatly complicate the fonts logic of xorg-3
inherit font xorg-3 meson

DESCRIPTION="X.Org font encodings"

KEYWORDS="amd64"

BDEPEND="x11-apps/mkfontscale"

# Override xorg-3's src_prepare
src_prepare() {
	default
}

src_configure() {
	local emesonargs=(
		-Dfontrootdir="${EPREFIX}"/usr/share/fonts
	)
	meson_src_configure
}
