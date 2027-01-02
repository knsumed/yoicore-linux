# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

CRATES="
	aho-corasick@1.1.3
	anyhow@1.0.81
	autocfg@1.2.0
	bitflags@2.5.0
	block@0.1.6
	bytemuck@1.15.0
	byteorder@1.5.0
	cairo-rs@0.19.2
	cairo-sys-rs@0.19.2
	cc@1.0.90
	cfg-expr@0.15.7
	cfg-if@1.0.0
	either@1.10.0
	env_logger@0.10.2
	equivalent@1.0.1
	field-offset@0.3.6
	futures-channel@0.3.30
	futures-core@0.3.30
	futures-executor@0.3.30
	futures-io@0.3.30
	futures-macro@0.3.30
	futures-task@0.3.30
	futures-util@0.3.30
	gdk-pixbuf@0.19.2
	gdk-pixbuf-sys@0.19.0
	gdk4@0.8.1
	gdk4-sys@0.8.1
	gettext-rs@0.7.0
	gettext-sys@0.21.3
	gio@0.19.3
	gio-sys@0.19.0
	glib@0.19.3
	glib-macros@0.19.3
	glib-sys@0.19.0
	glob@0.3.1
	gobject-sys@0.19.0
	graphene-rs@0.19.2
	graphene-sys@0.19.0
	gsk4@0.8.1
	gsk4-sys@0.8.1
	gstreamer@0.22.3
	gstreamer-net@0.22.0
	gstreamer-net-sys@0.22.0
	gstreamer-rtsp@0.22.0
	gstreamer-rtsp-server@0.22.0
	gstreamer-rtsp-server-sys@0.22.0
	gstreamer-rtsp-sys@0.22.0
	gstreamer-sdp@0.22.0
	gstreamer-sdp-sys@0.22.0
	gstreamer-sys@0.22.2
	gtk4@0.8.1
	gtk4-macros@0.8.1
	gtk4-sys@0.8.1
	hashbrown@0.14.3
	heck@0.5.0
	hermit-abi@0.3.9
	humantime@2.1.0
	image@0.25.0
	indexmap@2.2.6
	ipnetwork@0.20.0
	is-terminal@0.4.12
	itertools@0.12.1
	lazy_static@1.4.0
	libadwaita@0.6.0
	libadwaita-sys@0.6.0
	libc@0.2.153
	locale_config@0.3.0
	log@0.4.21
	malloc_buf@0.0.6
	memchr@2.7.2
	memoffset@0.9.1
	muldiv@1.0.1
	no-std-net@0.6.0
	num-integer@0.1.46
	num-rational@0.4.1
	num-traits@0.2.18
	objc@0.2.7
	objc-foundation@0.1.1
	objc_id@0.1.1
	once_cell@1.19.0
	option-operations@0.5.0
	pango@0.19.3
	pango-sys@0.19.0
	paste@1.0.14
	pin-project-lite@0.2.14
	pin-utils@0.1.0
	pkg-config@0.3.30
	pnet@0.34.0
	pnet_base@0.34.0
	pnet_datalink@0.34.0
	pnet_macros@0.34.0
	pnet_macros_support@0.34.0
	pnet_packet@0.34.0
	pnet_sys@0.34.0
	pnet_transport@0.34.0
	pretty_env_logger@0.5.0
	proc-macro-crate@3.1.0
	proc-macro-error@1.0.4
	proc-macro-error-attr@1.0.4
	proc-macro2@1.0.79
	qrcode@0.14.0
	quote@1.0.35
	regex@1.10.4
	regex-automata@0.4.6
	regex-syntax@0.8.3
	rustc_version@0.4.0
	semver@1.0.22
	serde@1.0.197
	serde_derive@1.0.197
	serde_spanned@0.6.5
	slab@0.4.9
	smallvec@1.13.2
	syn@1.0.109
	syn@2.0.57
	system-deps@6.2.2
	target-lexicon@0.12.14
	temp-dir@0.1.13
	termcolor@1.4.1
	thiserror@1.0.58
	thiserror-impl@1.0.58
	toml@0.8.12
	toml_datetime@0.6.5
	toml_edit@0.21.1
	toml_edit@0.22.9
	unicode-ident@1.0.12
	version-compare@0.2.0
	version_check@0.9.4
	winapi@0.3.9
	winapi-i686-pc-windows-gnu@0.4.0
	winapi-util@0.1.6
	winapi-x86_64-pc-windows-gnu@0.4.0
	windows-sys@0.52.0
	windows-targets@0.52.4
	windows_aarch64_gnullvm@0.52.4
	windows_aarch64_msvc@0.52.4
	windows_i686_gnu@0.52.4
	windows_i686_msvc@0.52.4
	windows_x86_64_gnu@0.52.4
	windows_x86_64_gnullvm@0.52.4
	windows_x86_64_msvc@0.52.4
	winnow@0.5.40
	winnow@0.6.5
"

inherit cargo gnome2-utils meson xdg

DESCRIPTION="Share current computer audio playback in the form of an RTSP stream"
HOMEPAGE="https://apps.gnome.org/AudioSharing"
SRC_URI="
	https://gitlab.gnome.org/World/AudioSharing/-/archive/${PV}/AudioSharing-${PV}.tar.bz2 -> ${P}.tar.bz2
	${CARGO_CRATE_URIS}
"
S="${WORKDIR}/AudioSharing-${PV}"

LICENSE="GPL-3+"
# Dependent crate licenses
LICENSE+=" Apache-2.0 MIT Unicode-DFS-2016"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	dev-libs/glib:2
	gui-libs/gtk:4
	gui-libs/libadwaita:1
	media-libs/graphene
	media-libs/gst-plugins-base:1.0
	media-libs/gst-plugins-good:1.0
	media-libs/gst-rtsp-server
	media-libs/gstreamer:1.0
	x11-libs/cairo
"
RDEPEND="${DEPEND}"
BDEPEND="
	dev-libs/appstream
	virtual/pkgconfig
"

QA_FLAGS_IGNORED="usr/bin/.*"

src_configure() {
	meson_src_configure
	# upstream sets CARGO_HOME to this directory: point it to the vendored crates
	ln -s "${CARGO_HOME}" "${BUILD_DIR}/cargo-home" || die
}

src_compile() {
	meson_src_compile
}

src_install() {
	meson_src_install
}

pkg_postinst() {
	xdg_pkg_postinst
	gnome2_schemas_update
}

pkg_postrm() {
	xdg_pkg_postrm
	gnome2_schemas_update
}
