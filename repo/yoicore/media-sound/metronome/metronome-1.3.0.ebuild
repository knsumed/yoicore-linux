# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

CRATES="
	aho-corasick@0.7.18
	anyhow@1.0.56
	atomic_refcell@0.1.9
	atty@0.2.14
	autocfg@1.1.0
	bitflags@1.3.2
	block@0.1.6
	cairo-rs@0.17.0
	cairo-sys-rs@0.17.0
	cc@1.0.73
	cfg-expr@0.10.2
	cfg-if@1.0.0
	env_logger@0.7.1
	field-offset@0.3.4
	futures-channel@0.3.21
	futures-core@0.3.21
	futures-executor@0.3.21
	futures-io@0.3.21
	futures-macro@0.3.21
	futures-task@0.3.21
	futures-util@0.3.21
	gdk-pixbuf@0.17.0
	gdk-pixbuf-sys@0.17.0
	gdk4@0.6.2
	gdk4-sys@0.6.2
	gettext-rs@0.7.0
	gettext-sys@0.21.3
	gio@0.17.3
	gio-sys@0.17.0
	glib@0.17.3
	glib-macros@0.17.3
	glib-sys@0.17.2
	gobject-sys@0.17.0
	graphene-rs@0.17.1
	graphene-sys@0.17.0
	gsk4@0.6.2
	gsk4-sys@0.6.2
	gstreamer@0.20.2
	gstreamer-base@0.20.0
	gstreamer-base-sys@0.20.0
	gstreamer-player@0.20.0
	gstreamer-player-sys@0.20.0
	gstreamer-sys@0.20.0
	gstreamer-video@0.20.2
	gstreamer-video-sys@0.20.0
	gtk4@0.6.2
	gtk4-macros@0.6.0
	gtk4-sys@0.6.2
	heck@0.4.0
	hermit-abi@0.1.19
	humantime@1.3.0
	lazy_static@1.4.0
	libadwaita@0.3.1
	libadwaita-sys@0.3.0
	libc@0.2.123
	locale_config@0.3.0
	log@0.4.16
	malloc_buf@0.0.6
	memchr@2.5.0
	memoffset@0.6.5
	muldiv@1.0.1
	num-integer@0.1.44
	num-rational@0.4.1
	num-traits@0.2.14
	objc@0.2.7
	objc-foundation@0.1.1
	objc_id@0.1.1
	once_cell@1.10.0
	option-operations@0.5.0
	pango@0.17.0
	pango-sys@0.17.0
	paste@1.0.7
	pest@2.1.3
	pin-project-lite@0.2.8
	pin-utils@0.1.0
	pkg-config@0.3.25
	pretty-hex@0.3.0
	pretty_env_logger@0.4.0
	proc-macro-crate@1.1.3
	proc-macro-error@1.0.4
	proc-macro-error-attr@1.0.4
	proc-macro2@1.0.37
	quick-error@1.2.3
	quote@1.0.18
	regex@1.5.5
	regex-syntax@0.6.25
	rustc_version@0.3.3
	semver@0.11.0
	semver-parser@0.10.2
	serde@1.0.136
	slab@0.4.6
	smallvec@1.8.0
	syn@1.0.91
	system-deps@6.0.2
	temp-dir@0.1.11
	termcolor@1.1.3
	thiserror@1.0.30
	thiserror-impl@1.0.30
	toml@0.5.8
	ucd-trie@0.1.3
	unicode-xid@0.2.2
	version-compare@0.1.0
	version_check@0.9.4
	winapi@0.3.9
	winapi-i686-pc-windows-gnu@0.4.0
	winapi-util@0.1.5
	winapi-x86_64-pc-windows-gnu@0.4.0
"

inherit cargo gnome2-utils meson xdg

DESCRIPTION="Beats the rhythm for you to keep the tempo"
HOMEPAGE="https://gitlab.gnome.org/World/metronome"
SRC_URI="
	https://gitlab.gnome.org/World/metronome/-/archive/${PV}/metronome-${PV}.tar.bz2
	${CARGO_CRATE_URIS}
"

LICENSE="GPL-3+"
# Dependent crate licenses
LICENSE+=" Apache-2.0 MIT"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	dev-libs/glib:2
	gui-libs/gtk:4
	gui-libs/libadwaita:1
	media-libs/gst-plugins-bad:1.0
	media-libs/gstreamer:1.0
	x11-libs/cairo
"
RDEPEND="
	${DEPEND}
	media-libs/gst-plugins-base:1.0
	media-libs/gst-plugins-good:1.0
"
BDEPEND="
	dev-libs/appstream
	dev-util/blueprint-compiler
	dev-util/desktop-file-utils
	dev-util/gtk-update-icon-cache
	sys-devel/gettext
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
