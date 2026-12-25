# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

RUST_MIN_VER="1.92.0"

CRATES="
	aho-corasick@1.1.5
	ascii@1.1.0
	bitflags@2.13.2
	bytecount@0.6.9
	byteorder@1.5.1
	cairo-rs@0.22.11
	cairo-sys-rs@0.22.9
	cc@1.15.0
	cfg-expr@0.20.11
	cfg-if@1.0.5
	crc32fast@1.5.6
	dirs@7.0.0
	dirs-sys@0.5.0
	either@1.19.0
	equivalent@1.0.3
	fallible-iterator@0.3.0
	fallible-streaming-iterator@0.1.9
	find-msvc-tools@0.1.18
	foldhash@0.2.0
	futures-channel@0.3.34
	futures-core@0.3.34
	futures-executor@0.3.34
	futures-io@0.3.34
	futures-macro@0.3.34
	futures-task@0.3.34
	futures-util@0.3.34
	gio@0.22.11
	gio-sys@0.22.11
	glib@0.22.11
	glib-macros@0.22.11
	glib-sys@0.22.11
	gobject-sys@0.22.9
	hashbrown@0.17.2
	hashlink@0.12.3
	heck@0.5.0
	indexmap@2.15.0
	itertools@0.15.0
	lazy_static@1.5.1
	lib_game_detector@0.0.40
	libc@0.2.191
	libredox@0.1.25
	libsqlite3-sys@0.40.0
	log@0.4.35
	matchers@0.2.0
	memchr@2.8.4
	minimal-lexical@0.2.1
	nom@7.1.3
	nom@8.0.0
	nom_locate@4.2.0
	nu-ansi-term@0.50.3
	once_cell@1.21.4
	option-ext@0.2.0
	pango@0.22.9
	pango-sys@0.22.11
	pin-project-lite@0.2.19
	pkg-config@0.3.34
	proc-macro2@1.0.107
	quote@1.0.47
	redb@4.6.0
	redox_users@0.5.3
	regex-automata@0.4.19
	regex-syntax@0.8.12
	rofi-mode@0.6.0
	rofi-plugin-sys@0.7.0
	rsqlite-vfs@0.2.0
	rusqlite@0.43.0
	same-file@1.0.6
	serde@1.0.230
	serde_core@1.0.230
	serde_derive@1.0.230
	serde_spanned@1.1.3
	sharded-slab@0.1.7
	shlex@2.0.1
	slab@0.4.12
	smallvec@1.16.6
	sqlite-wasm-rs@0.6.3
	steam_shortcuts_util@1.1.9
	syn@3.0.10
	system-deps@9.0.1
	target-lexicon@0.13.5
	test-case@3.4.1
	test-case-core@3.4.1
	test-case-macros@3.4.1
	thiserror@2.0.21
	thiserror-impl@2.0.21
	thread_local@1.1.10
	toml@1.2.3+spec-1.1.0
	toml_datetime@1.1.3+spec-1.1.0
	toml_parser@1.1.7+spec-1.1.0
	toml_writer@1.2.0+spec-1.1.0
	tracing@0.1.45
	tracing-attributes@0.1.32
	tracing-core@0.1.37
	tracing-log@0.2.0
	tracing-subscriber@0.3.24
	unicode-ident@1.0.27
	valuable@0.1.1
	vcpkg@0.2.15
	version-compare@0.2.2
	walkdir@2.5.1
	winapi-util@0.1.11
	windows-link@0.101.0
	windows-link@0.2.1
	windows-sys@0.101.0
	windows-sys@0.61.2
	winnow@1.0.5
"

inherit cargo

DESCRIPTION="Rofi plugin that lists and starts installed games"
HOMEPAGE="https://github.com/Rolv-Apneseth/rofi-games"
SRC_URI="
	https://github.com/Rolv-Apneseth/rofi-games/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
	${CARGO_CRATE_URIS}
"

LICENSE="AGPL-3"
# Dependent crate licenses
LICENSE+=" Apache-2.0-with-LLVM-exceptions MIT MPL-2.0 Unicode-3.0 ZLIB"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	dev-db/sqlite:3
	dev-libs/glib:2
	x11-libs/cairo
	x11-libs/pango
"
RDEPEND="${DEPEND}"
BDEPEND="
	virtual/pkgconfig
"

QA_FLAGS_IGNORED="usr/bin/.*"

src_configure() {
	export LIBSQLITE3_SYS_USE_PKG_CONFIG=1
	cargo_src_configure
}

src_install() {
	exeinto /usr/lib/rofi
	newexe "$(cargo_target_dir)"/librofi_games.so games.so
	insinto /usr/share/rofi/themes
	doins themes/*.rasi
	einstalldocs
}
