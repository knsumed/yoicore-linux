# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

CRATES="
	adler2@2.0.0
	aho-corasick@1.1.3
	autocfg@1.3.0
	bitflags@2.6.0
	block@0.1.6
	byteorder@1.5.0
	cairo-rs@0.20.1
	cairo-sys-rs@0.20.0
	cc@1.1.21
	cfg-expr@0.16.0
	cfg-if@1.0.0
	crc32fast@1.4.2
	crossbeam-deque@0.8.5
	crossbeam-epoch@0.9.18
	crossbeam-utils@0.8.20
	either@1.13.0
	endi@1.1.0
	equivalent@1.0.1
	field-offset@0.3.6
	flate2@1.0.33
	futures-channel@0.3.30
	futures-core@0.3.30
	futures-executor@0.3.30
	futures-io@0.3.30
	futures-macro@0.3.30
	futures-task@0.3.30
	futures-util@0.3.30
	gdk-pixbuf@0.20.1
	gdk-pixbuf-sys@0.20.1
	gdk4@0.9.0
	gdk4-sys@0.9.0
	gettext-rs@0.6.0
	gettext-rs@0.7.1
	gettext-sys@0.21.4
	gio@0.20.1
	gio-sys@0.20.1
	glib@0.20.3
	glib-macros@0.20.3
	glib-sys@0.20.2
	gobject-sys@0.20.1
	graphene-rs@0.20.1
	graphene-sys@0.20.1
	gsk4@0.9.0
	gsk4-sys@0.9.0
	gtk4@0.9.1
	gtk4-macros@0.9.1
	gtk4-sys@0.9.0
	gvdb@0.7.1
	gvdb-macros@0.1.13
	hashbrown@0.14.5
	heck@0.5.0
	i18n-format@0.2.0
	indexmap@2.5.0
	itertools@0.11.0
	itoa@1.0.11
	lazy_static@1.5.0
	libadwaita@0.7.2
	libadwaita-sys@0.7.2
	libc@0.2.158
	litrs@0.4.1
	locale_config@0.3.0
	malloc_buf@0.0.6
	memchr@2.7.4
	memoffset@0.9.1
	miniz_oxide@0.8.0
	objc@0.2.7
	objc-foundation@0.1.1
	objc_id@0.1.1
	once_cell@1.19.0
	pango@0.20.1
	pango-sys@0.20.1
	pin-project-lite@0.2.14
	pin-utils@0.1.0
	pkg-config@0.3.30
	proc-macro-crate@3.2.0
	proc-macro2@1.0.86
	quick-xml@0.36.1
	quote@1.0.37
	rayon@1.10.0
	rayon-core@1.12.1
	regex@1.10.6
	regex-automata@0.4.7
	regex-syntax@0.8.4
	rustc_version@0.4.1
	ryu@1.0.18
	same-file@1.0.6
	semver@1.0.23
	serde@1.0.210
	serde_derive@1.0.210
	serde_json@1.0.128
	serde_spanned@0.6.7
	shlex@1.3.0
	slab@0.4.9
	smallvec@1.13.2
	static_assertions@1.1.0
	syn@2.0.77
	system-deps@7.0.2
	target-lexicon@0.12.16
	temp-dir@0.1.13
	toml@0.8.19
	toml_datetime@0.6.8
	toml_edit@0.22.21
	unicode-ident@1.0.13
	version-compare@0.2.0
	walkdir@2.5.0
	winapi@0.3.9
	winapi-i686-pc-windows-gnu@0.4.0
	winapi-util@0.1.9
	winapi-x86_64-pc-windows-gnu@0.4.0
	windows-sys@0.52.0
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
	winnow@0.6.18
	zerocopy@0.7.35
	zerocopy-derive@0.7.35
	zvariant@4.2.0
	zvariant_derive@4.2.0
	zvariant_utils@2.1.0
"

inherit cargo gnome2-utils meson xdg

DESCRIPTION="Look up guitar chords"
HOMEPAGE="https://apps.gnome.org/Fretboard"
SRC_URI="
	https://github.com/bragefuglseth/fretboard/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
	${CARGO_CRATE_URIS}
"

LICENSE="GPL-3+"
# Dependent crate licenses
LICENSE+=" Apache-2.0 MIT Unicode-DFS-2016"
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
