# Copyright 2024 Fabio Scaccabarozzi
# Distributed under the terms of the GNU General Public License v3

EAPI=8

inherit cosmic-de-r2

DESCRIPTION="display background service for COSMIC DE"
HOMEPAGE="https://github.com/pop-os/cosmic-bg"

SRC_URI="https://github.com/fsvm88/cosmic-overlay/releases/download/${PV}/${PN}-${PV}.full.tar.zst"

# use cargo-license for a more accurate license picture
LICENSE="MPL-2.0"
SLOT="0"
KEYWORDS="amd64"
IUSE+=" +avif"

RDEPEND+="
	avif? ( >=media-libs/dav1d-1.4.2 )
"

src_prepare() {
	cosmic-de-r2_src_prepare
	# yoiCore: the wallpaper of the other desktops. "#true" cannot be read.
	sed -i -e 's|/usr/share/backgrounds/cosmic/[^"]*|/usr/share/backgrounds/yoicore.png|' \
		-e 's|#true|true|' data/{,dark/,light/}v1/all || die
}

src_configure() {
	local myfeatures=(
		$(usev avif "avif")
	)

	cosmic-de-r2_src_configure --no-default-features
}

src_install() {
	dobin "$(cosmic-common_target_dir)/$PN"

	insinto /usr/share/cosmic/com.system76.CosmicBackground/v1
	doins data/v1/*
	# Since 1.12 only these are read: without them the background was grey.
	insinto /usr/share/cosmic/com.system76.CosmicBackground.Dark/v1
	doins data/dark/v1/*
	insinto /usr/share/cosmic/com.system76.CosmicBackground.Light/v1
	doins data/light/v1/*
}
