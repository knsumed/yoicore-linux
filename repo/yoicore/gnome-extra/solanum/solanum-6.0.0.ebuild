# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

CRATES="
	aho-corasick@1.1.3
	atomic_refcell@0.1.13
	autocfg@1.4.0
	bitflags@2.9.0
	block@0.1.6
	cairo-rs@0.20.7
	cairo-sys-rs@0.20.7
	cc@1.2.18
	cfg-expr@0.17.2
	cfg-if@1.0.0
	either@1.15.0
	equivalent@1.0.2
	field-offset@0.3.6
	futures-channel@0.3.31
	futures-core@0.3.31
	futures-executor@0.3.31
	futures-io@0.3.31
	futures-macro@0.3.31
	futures-task@0.3.31
	futures-util@0.3.31
	gdk-pixbuf@0.20.9
	gdk-pixbuf-sys@0.20.7
	gdk4@0.9.6
	gdk4-sys@0.9.6
	gettext-rs@0.7.2
	gettext-sys@0.22.5
	gio@0.20.9
	gio-sys@0.20.9
	glib@0.20.9
	glib-macros@0.19.9
	glib-macros@0.20.7
	glib-sys@0.20.9
	gobject-sys@0.20.9
	graphene-rs@0.20.9
	graphene-sys@0.20.7
	gsk4@0.9.6
	gsk4-sys@0.9.6
	gstreamer@0.23.5
	gstreamer-base@0.23.5
	gstreamer-base-sys@0.23.5
	gstreamer-play@0.23.5
	gstreamer-play-sys@0.23.5
	gstreamer-sys@0.23.5
	gstreamer-video@0.23.5
	gstreamer-video-sys@0.23.5
	gtk4@0.9.6
	gtk4-macros@0.9.5
	gtk4-sys@0.9.6
	hashbrown@0.15.2
	heck@0.5.0
	indexmap@2.9.0
	itertools@0.13.0
	lazy_static@1.5.0
	libadwaita@0.7.2
	libadwaita-sys@0.7.2
	libc@0.2.171
	locale_config@0.3.0
	malloc_buf@0.0.6
	memchr@2.7.4
	memoffset@0.9.1
	muldiv@1.0.1
	num-integer@0.1.46
	num-rational@0.4.2
	num-traits@0.2.19
	objc@0.2.7
	objc-foundation@0.1.1
	objc_id@0.1.1
	once_cell@1.21.3
	option-operations@0.5.0
	pango@0.20.9
	pango-sys@0.20.9
	paste@1.0.15
	pin-project-lite@0.2.16
	pin-utils@0.1.0
	pkg-config@0.3.32
	proc-macro-crate@3.3.0
	proc-macro2@1.0.94
	quote@1.0.40
	regex@1.11.1
	regex-automata@0.4.9
	regex-syntax@0.8.5
	rustc_version@0.4.1
	semver@1.0.26
	serde@1.0.219
	serde_derive@1.0.219
	serde_spanned@0.6.8
	shlex@1.3.0
	slab@0.4.9
	smallvec@1.15.0
	syn@2.0.100
	system-deps@7.0.3
	target-lexicon@0.12.16
	temp-dir@0.1.14
	thiserror@2.0.12
	thiserror-impl@2.0.12
	toml@0.8.20
	toml_datetime@0.6.8
	toml_edit@0.22.24
	unicode-ident@1.0.18
	version-compare@0.2.0
	winapi@0.3.9
	winapi-i686-pc-windows-gnu@0.4.0
	winapi-x86_64-pc-windows-gnu@0.4.0
	windows-sys@0.59.0
	windows-targets@0.52.6
	windows_aarch64_gnullvm@0.52.6
	windows_aarch64_msvc@0.52.6
	windows_i686_gnu@0.52.6
	windows_i686_gnullvm@0.52.6
	windows_i686_msvc@0.52.6
	windows_x86_64_gnu@0.52.6
	windows_x86_64_gnullvm@0.52.6
	windows_x86_64_msvc@0.52.6
	winnow@0.7.4
"

inherit cargo gnome2-utils meson xdg

DESCRIPTION="Pomodoro timer for the GNOME desktop"
HOMEPAGE="https://apps.gnome.org/Solanum"
SRC_URI="
	https://gitlab.gnome.org/World/Solanum/-/archive/${PV}/Solanum-${PV}.tar.bz2 -> ${P}.tar.bz2
	${CARGO_CRATE_URIS}
"
S="${WORKDIR}/Solanum-${PV}"

LICENSE="GPL-3+"
# Dependent crate licenses
LICENSE+=" Apache-2.0 MIT Unicode-3.0"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	dev-libs/glib:2
	gui-libs/gtk:4
	gui-libs/libadwaita:1
	media-libs/gst-plugins-bad:1.0
	media-libs/gst-plugins-base:1.0
	media-libs/gst-plugins-good:1.0
	media-libs/gstreamer:1.0
	x11-libs/cairo
"
RDEPEND="${DEPEND}"
BDEPEND="
	dev-libs/appstream
	dev-util/blueprint-compiler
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
