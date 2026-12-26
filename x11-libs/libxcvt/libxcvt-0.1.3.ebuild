# Copyright 2021-2025 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit xorg-3 meson

if [[ ${PV} != *9999* ]]; then
	KEYWORDS="amd64"
fi

DESCRIPTION="X.Org xcvt library and cvt program"

# Override xorg-3's src_prepare
src_prepare() {
	default
}
