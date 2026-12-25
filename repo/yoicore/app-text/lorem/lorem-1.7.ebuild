# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

CRATES="
	aho-corasick@1.1.5
	anstream@1.0.0
	anstyle@1.0.14
	anstyle-parse@1.0.0
	anstyle-query@1.1.5
	anstyle-wincon@3.0.11
	autocfg@1.5.1
	bitflags@2.13.2
	block@0.1.6
	cairo-rs@0.22.9
	cairo-sys-rs@0.22.9
	cc@1.4.6
	cfg-expr@0.20.9
	cfg-if@1.0.5
	colorchoice@1.0.5
	env_filter@2.0.0
	env_logger@0.11.11
	equivalent@1.0.2
	field-offset@0.3.6
	find-msvc-tools@0.1.12
	futures-channel@0.3.34
	futures-core@0.3.34
	futures-executor@0.3.34
	futures-io@0.3.34
	futures-macro@0.3.34
	futures-task@0.3.34
	futures-util@0.3.34
	gdk-pixbuf@0.22.0
	gdk-pixbuf-sys@0.22.9
	gdk4@0.11.4
	gdk4-sys@0.11.4
	getrandom@0.2.17
	gettext-rs@0.8.0
	gettext-sys@0.27.0
	gio@0.22.9
	gio-sys@0.22.9
	glib@0.22.9
	glib-macros@0.22.9
	glib-sys@0.22.9
	gobject-sys@0.22.9
	graphene-rs@0.22.8
	graphene-sys@0.22.9
	gsk4@0.11.4
	gsk4-sys@0.11.4
	gtk4@0.11.4
	gtk4-macros@0.11.4
	gtk4-sys@0.11.4
	hashbrown@0.17.1
	heck@0.5.0
	indexmap@2.14.2
	is_terminal_polyfill@1.70.2
	lazy_static@1.5.0
	libadwaita@0.9.2
	libadwaita-sys@0.9.2
	libc@0.2.189
	lipsum@0.9.1
	locale_config@0.3.0
	log@0.4.34
	malloc_buf@0.0.6
	memchr@2.8.3
	memoffset@0.9.1
	objc@0.2.7
	objc-foundation@0.1.1
	objc_id@0.1.1
	once_cell_polyfill@1.70.2
	pango@0.22.9
	pango-sys@0.22.9
	pin-project-lite@0.2.17
	pkg-config@0.3.34
	ppv-lite86@0.2.21
	proc-macro-crate@3.5.0
	proc-macro2@1.0.107
	quote@1.0.47
	rand@0.8.8
	rand_chacha@0.3.1
	rand_core@0.6.4
	regex@1.13.1
	regex-automata@0.4.18
	regex-syntax@0.8.11
	rustc_version@0.4.1
	semver@1.0.28
	serde_core@1.0.229
	serde_derive@1.0.229
	serde_spanned@1.1.1
	shlex@2.0.1
	slab@0.4.12
	smallvec@1.16.1
	syn@2.0.119
	syn@3.0.6
	system-deps@7.0.8
	system-deps@9.0.0
	target-lexicon@0.13.5
	temp-dir@0.1.16
	toml@1.1.6+spec-1.1.0
	toml_datetime@1.1.1+spec-1.1.0
	toml_edit@0.25.15+spec-1.1.0
	toml_parser@1.1.3+spec-1.1.0
	toml_writer@1.1.2+spec-1.1.0
	unicode-ident@1.0.26
	utf8parse@0.2.2
	version-compare@0.2.1
	wasi@0.11.1+wasi-snapshot-preview1
	winapi@0.3.9
	winapi-i686-pc-windows-gnu@0.4.0
	winapi-x86_64-pc-windows-gnu@0.4.0
	windows-link@0.2.1
	windows-sys@0.61.2
	winnow@1.0.4
	zerocopy@0.8.57
	zerocopy-derive@0.8.57
"

inherit cargo gnome2-utils meson xdg

DESCRIPTION="Simple app to generate the Lorem Ipsum placeholder text"
HOMEPAGE="https://apps.gnome.org/Lorem"
SRC_URI="
	https://gitlab.gnome.org/World/design/lorem/-/archive/${PV}/lorem-${PV}.tar.bz2 -> ${P}.tar.bz2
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
