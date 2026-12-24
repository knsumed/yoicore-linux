# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit pantheon

DESCRIPTION="Real-time charting library for GTK 4"

LICENSE="MIT"
KEYWORDS="amd64"

DEPEND="
	dev-libs/libgee:0.8=
	gui-libs/gtk:4
"
RDEPEND="${DEPEND}"

src_prepare() {
	pantheon_src_prepare
	# yoiCore: test and example programs, need an X server to configure.
	sed -i "/^subdir('\(tests\|examples\)')/d" meson.build || die
}

src_configure() {
	local emesonargs=( -Ddocs=false )
	meson_src_configure
}
