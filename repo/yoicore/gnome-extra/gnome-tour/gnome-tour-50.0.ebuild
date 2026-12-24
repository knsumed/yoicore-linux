# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

RUST_MIN_VER="1.92.0"

CRATES="
	aho-corasick@1.1.4
	anstream@0.6.21
	anstyle@1.0.13
	anstyle-parse@0.2.7
	anstyle-query@1.1.5
	anstyle-wincon@3.0.11
	autocfg@1.5.0
	bitflags@2.11.0
	block@0.1.6
	cairo-rs@0.22.0
	cairo-sys-rs@0.22.0
	cc@1.2.56
	cfg-expr@0.20.6
	colorchoice@1.0.4
	env_filter@1.0.0
	env_logger@0.11.9
	equivalent@1.0.2
	field-offset@0.3.6
	find-msvc-tools@0.1.9
	futures-channel@0.3.32
	futures-core@0.3.32
	futures-executor@0.3.32
	futures-io@0.3.32
	futures-macro@0.3.32
	futures-task@0.3.32
	futures-util@0.3.32
	gdk-pixbuf@0.22.0
	gdk-pixbuf-sys@0.22.0
	gdk4@0.11.0
	gdk4-sys@0.11.0
	gettext-rs@0.7.7
	gettext-sys@0.26.0
	gio@0.22.1
	gio-sys@0.22.0
	glib@0.22.0
	glib-macros@0.22.0
	glib-sys@0.22.0
	gobject-sys@0.22.0
	graphene-rs@0.22.0
	graphene-sys@0.22.0
	gsk4@0.11.0
	gsk4-sys@0.11.0
	gtk4@0.11.0
	gtk4-macros@0.11.0
	gtk4-sys@0.11.0
	hashbrown@0.16.1
	heck@0.5.0
	indexmap@2.13.0
	is_terminal_polyfill@1.70.2
	jiff@0.2.21
	jiff-static@0.2.21
	lazy_static@1.5.0
	libadwaita@0.9.1
	libadwaita-sys@0.9.1
	libc@0.2.182
	locale_config@0.3.0
	log@0.4.29
	malloc_buf@0.0.6
	memchr@2.8.0
	memoffset@0.9.1
	objc@0.2.7
	objc-foundation@0.1.1
	objc_id@0.1.1
	once_cell_polyfill@1.70.2
	pango@0.22.0
	pango-sys@0.22.0
	pin-project-lite@0.2.17
	pkg-config@0.3.32
	portable-atomic@1.13.1
	portable-atomic-util@0.2.5
	proc-macro-crate@3.4.0
	proc-macro2@1.0.106
	quote@1.0.44
	regex@1.12.3
	regex-automata@0.4.14
	regex-syntax@0.8.10
	rustc_version@0.4.1
	semver@1.0.27
	serde_core@1.0.228
	serde_derive@1.0.228
	serde_spanned@1.0.4
	shlex@1.3.0
	slab@0.4.12
	smallvec@1.15.1
	syn@2.0.117
	system-deps@7.0.7
	target-lexicon@0.13.3
	temp-dir@0.1.16
	toml@0.9.12+spec-1.1.0
	toml_datetime@0.7.5+spec-1.1.0
	toml_edit@0.23.10+spec-1.0.0
	toml_parser@1.0.9+spec-1.1.0
	toml_writer@1.0.6+spec-1.1.0
	unicode-ident@1.0.24
	utf8parse@0.2.2
	version-compare@0.2.1
	winapi@0.3.9
	winapi-i686-pc-windows-gnu@0.4.0
	winapi-x86_64-pc-windows-gnu@0.4.0
	windows-link@0.2.1
	windows-sys@0.61.2
	winnow@0.7.14
"

inherit cargo gnome2-utils meson xdg

DESCRIPTION="Guided tour and greeter for GNOME"
HOMEPAGE="https://apps.gnome.org/Tour"
SRC_URI="
	https://download.gnome.org/sources/gnome-tour/50/gnome-tour-${PV}.tar.xz
	${CARGO_CRATE_URIS}
"

LICENSE="GPL-3+"
# Dependent crate licenses
LICENSE+=" Apache-2.0 MIT Unicode-3.0"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	dev-libs/glib:2
	gui-libs/gtk:4
	gui-libs/libadwaita:1
	x11-libs/cairo
"
RDEPEND="${DEPEND}"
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
