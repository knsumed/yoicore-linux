# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

CRATES="
	adler2@2.0.0
	aho-corasick@1.1.3
	autocfg@1.4.0
	bitflags@2.8.0
	block@0.1.6
	byteorder@1.5.0
	bytes@1.9.0
	cairo-rs@0.20.7
	cairo-sys-rs@0.20.7
	cc@1.2.10
	cfg-expr@0.17.2
	cfg-if@1.0.0
	cfg_aliases@0.2.1
	crc32fast@1.4.2
	crossbeam-channel@0.5.14
	crossbeam-deque@0.8.6
	crossbeam-epoch@0.9.18
	crossbeam-utils@0.8.21
	discord-presence@1.5.0
	either@1.13.0
	endi@1.1.0
	equivalent@1.0.1
	field-offset@0.3.6
	flate2@1.0.35
	futures-channel@0.3.31
	futures-core@0.3.31
	futures-executor@0.3.31
	futures-io@0.3.31
	futures-macro@0.3.31
	futures-task@0.3.31
	futures-util@0.3.31
	gdk-pixbuf@0.20.7
	gdk-pixbuf-sys@0.20.7
	gdk4@0.9.5
	gdk4-sys@0.9.5
	getrandom@0.2.15
	gettext-rs@0.7.0
	gettext-sys@0.21.4
	gio@0.20.7
	gio-sys@0.20.8
	glib@0.20.7
	glib-macros@0.20.7
	glib-sys@0.20.7
	gobject-sys@0.20.7
	graphene-rs@0.20.7
	graphene-sys@0.20.7
	gsk4@0.9.5
	gsk4-sys@0.9.5
	gtk4@0.9.5
	gtk4-macros@0.9.5
	gtk4-sys@0.9.5
	gvdb@0.8.0
	gvdb-macros@0.1.14
	hashbrown@0.15.2
	heck@0.5.0
	i18n-format@0.2.0
	include_dir@0.7.4
	include_dir_macros@0.7.4
	indexmap@2.7.1
	itoa@1.0.14
	lazy_static@1.5.0
	libadwaita@0.7.1
	libadwaita-sys@0.7.1
	libc@0.2.169
	litrs@0.4.1
	locale_config@0.3.0
	lock_api@0.4.12
	log@0.4.25
	malloc_buf@0.0.6
	memchr@2.7.4
	memoffset@0.9.1
	miniz_oxide@0.8.3
	named_pipe@0.4.1
	nix@0.29.0
	num-derive@0.4.2
	num-traits@0.2.19
	objc@0.2.7
	objc-foundation@0.1.1
	objc_id@0.1.1
	pango@0.20.7
	pango-sys@0.20.7
	parking_lot@0.12.3
	parking_lot_core@0.9.10
	paste@1.0.15
	pin-project-lite@0.2.16
	pin-utils@0.1.0
	pkg-config@0.3.31
	ppv-lite86@0.2.20
	proc-macro-crate@3.2.0
	proc-macro-error-attr2@2.0.0
	proc-macro-error2@2.0.1
	proc-macro2@1.0.93
	quick-xml@0.37.2
	quork@0.8.1
	quork-proc@0.4.1
	quote@1.0.38
	rand@0.8.5
	rand_chacha@0.3.1
	rand_core@0.6.4
	rayon@1.10.0
	rayon-core@1.12.1
	redox_syscall@0.5.8
	regex@1.11.1
	regex-automata@0.4.9
	regex-syntax@0.8.5
	rustc_version@0.4.1
	rustversion@1.0.19
	ryu@1.0.18
	same-file@1.0.6
	scopeguard@1.2.0
	semver@1.0.25
	serde@1.0.217
	serde_derive@1.0.217
	serde_json@1.0.137
	serde_spanned@0.6.8
	shlex@1.3.0
	slab@0.4.9
	smallvec@1.13.2
	static_assertions@1.1.0
	strum@0.26.3
	strum_macros@0.26.4
	syn@2.0.96
	system-deps@7.0.3
	target-lexicon@0.12.16
	temp-dir@0.1.14
	thiserror@2.0.11
	thiserror-impl@2.0.11
	toml@0.8.19
	toml_datetime@0.6.8
	toml_edit@0.22.22
	unicode-ident@1.0.15
	unicode-segmentation@1.12.0
	unidecode@0.3.0
	uuid@1.12.1
	version-compare@0.2.0
	walkdir@2.5.0
	wasi@0.11.0+wasi-snapshot-preview1
	winapi@0.3.9
	winapi-i686-pc-windows-gnu@0.4.0
	winapi-util@0.1.9
	winapi-x86_64-pc-windows-gnu@0.4.0
	windows@0.58.0
	windows-core@0.58.0
	windows-implement@0.58.0
	windows-interface@0.58.0
	windows-result@0.2.0
	windows-strings@0.1.0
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
	winnow@0.6.24
	zerocopy@0.7.35
	zerocopy@0.8.14
	zerocopy-derive@0.7.35
	zerocopy-derive@0.8.14
	zvariant@5.2.0
	zvariant_derive@5.2.0
	zvariant_utils@3.1.0
"

inherit cargo gnome2-utils meson xdg

DESCRIPTION="Practice your typing skills"
HOMEPAGE="https://apps.gnome.org/Keypunch"
SRC_URI="
	https://github.com/bragefuglseth/keypunch/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
	${CARGO_CRATE_URIS}
"

LICENSE="GPL-3+"
# Dependent crate licenses
LICENSE+=" Apache-2.0 BSD MIT Unicode-3.0"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	dev-libs/glib:2
	gui-libs/gtk:4
	gui-libs/libadwaita:1
	media-libs/graphene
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
