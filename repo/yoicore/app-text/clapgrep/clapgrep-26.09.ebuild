# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

CRATES="
	aho-corasick@1.1.5
	anyhow@1.0.104
	autocfg@1.5.1
	bitflags@2.13.1
	block@0.1.6
	bstr@1.13.1
	bumpalo@3.20.3
	cairo-rs@0.22.9
	cairo-sys-rs@0.22.9
	cc@1.4.4
	cfg-expr@0.20.9
	cfg-if@1.0.4
	crc32fast@1.5.1
	crossbeam-deque@0.8.7
	crossbeam-epoch@0.9.20
	crossbeam-utils@0.8.22
	encoding_rs@0.8.35
	encoding_rs_io@0.1.8
	env_filter@2.0.0
	env_logger@0.11.11
	equivalent@1.0.2
	fastrand@2.5.0
	field-offset@0.3.6
	find-msvc-tools@0.1.11
	flate2@1.1.10
	flume@0.12.0
	futures-channel@0.3.34
	futures-core@0.3.34
	futures-executor@0.3.34
	futures-io@0.3.34
	futures-macro@0.3.34
	futures-sink@0.3.34
	futures-task@0.3.34
	futures-util@0.3.34
	gdk-pixbuf@0.22.0
	gdk-pixbuf-sys@0.22.9
	gdk4@0.11.4
	gdk4-sys@0.11.4
	getrandom@0.4.3
	gettext-rs@0.7.7
	gettext-sys@0.26.0
	gio@0.22.9
	gio-sys@0.22.9
	glib@0.22.9
	glib-macros@0.22.9
	glib-sys@0.22.9
	glob@0.3.4
	globset@0.4.20
	gobject-sys@0.22.9
	graphene-rs@0.22.8
	graphene-sys@0.22.9
	grep@0.4.1
	grep-cli@0.1.12
	grep-matcher@0.1.9
	grep-printer@0.3.1
	grep-regex@0.1.14
	grep-searcher@0.1.17
	gsk4@0.11.4
	gsk4-sys@0.11.4
	gtk4@0.11.4
	gtk4-macros@0.11.4
	gtk4-sys@0.11.4
	hashbrown@0.17.1
	heck@0.5.0
	ignore@0.4.33
	indexmap@2.14.1
	itoa@1.0.18
	js-sys@0.3.104
	lazy_static@1.5.0
	libadwaita@0.9.2
	libadwaita-sys@0.9.2
	libc@0.2.189
	locale_config@0.3.0
	lock_api@0.4.14
	log@0.4.34
	malloc_buf@0.0.6
	memchr@2.8.3
	memmap2@0.9.11
	memoffset@0.9.1
	objc@0.2.7
	objc-foundation@0.1.1
	objc_id@0.1.1
	once_cell@1.21.4
	pango@0.22.9
	pango-sys@0.22.9
	pin-project-lite@0.2.17
	pkg-config@0.3.34
	poppler-rs@0.26.0
	poppler-sys-rs@0.26.0
	proc-macro-crate@3.5.0
	proc-macro2@1.0.107
	quick-xml@0.39.4
	quote@1.0.47
	r-efi@6.0.0
	regex@1.13.1
	regex-automata@0.4.18
	regex-syntax@0.8.11
	rustc_version@0.4.1
	rustversion@1.0.23
	same-file@1.0.6
	scopeguard@1.2.0
	semver@1.0.28
	serde@1.0.229
	serde_core@1.0.229
	serde_derive@1.0.229
	serde_json@1.0.151
	serde_spanned@1.1.1
	shlex@2.0.1
	simd-adler32@0.3.10
	slab@0.4.12
	smallvec@1.16.0
	sourceview5@0.11.2
	sourceview5-sys@0.11.2
	spin@0.9.9
	syn@2.0.119
	syn@3.0.4
	system-deps@7.0.8
	system-deps@9.0.0
	target-lexicon@0.13.5
	temp-dir@0.1.16
	termcolor@1.4.1
	toml@1.1.5+spec-1.1.0
	toml_datetime@1.1.1+spec-1.1.0
	toml_edit@0.25.13+spec-1.1.0
	toml_parser@1.1.3+spec-1.1.0
	toml_writer@1.1.2+spec-1.1.0
	typed-path@0.12.3
	unicode-ident@1.0.24
	version-compare@0.2.1
	walkdir@2.5.0
	wasm-bindgen@0.2.127
	wasm-bindgen-macro@0.2.127
	wasm-bindgen-macro-support@0.2.127
	wasm-bindgen-shared@0.2.127
	winapi@0.3.9
	winapi-i686-pc-windows-gnu@0.4.0
	winapi-util@0.1.11
	winapi-x86_64-pc-windows-gnu@0.4.0
	windows-link@0.2.1
	windows-sys@0.61.2
	winnow@1.0.4
	zip@8.6.0
	zlib-rs@0.6.7
	zmij@1.0.23
	zopfli@0.8.3
"

inherit cargo gnome2-utils meson xdg

DESCRIPTION="One app to search through all your files"
HOMEPAGE="https://github.com/luleyleo/clapgrep"
SRC_URI="
	https://github.com/luleyleo/clapgrep/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
	${CARGO_CRATE_URIS}
"

LICENSE="GPL-3+"
# Dependent crate licenses
LICENSE+=" Apache-2.0 BSD MIT Unicode-3.0 ZLIB"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	app-text/poppler[cairo]
	dev-libs/glib:2
	gui-libs/gtk:4
	gui-libs/gtksourceview:5
	gui-libs/libadwaita:1
	x11-libs/cairo
	x11-libs/pango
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
