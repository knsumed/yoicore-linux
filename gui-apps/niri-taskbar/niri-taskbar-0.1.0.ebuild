# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

RUST_MIN_VER="1.85.0"

CRATES="
	ahash@0.4.8
	aho-corasick@1.1.3
	async-channel@2.3.1
	atk@0.18.2
	atk-sys@0.18.2
	autocfg@1.4.0
	bitflags@2.9.0
	byteorder@1.5.0
	cairo-rs@0.18.5
	cairo-sys-rs@0.18.2
	cfg-expr@0.15.8
	cfg-if@1.0.0
	cfg_aliases@0.2.1
	concurrent-queue@2.5.0
	crossbeam-utils@0.8.21
	dirs@5.0.1
	dirs-sys@0.4.1
	dlv-list@0.2.3
	either@1.15.0
	equivalent@1.0.2
	event-listener@5.4.0
	event-listener-strategy@0.5.3
	field-offset@0.3.6
	file-locker@1.1.3
	freedesktop-icons@0.3.1
	freedesktop_entry_parser@1.3.0
	futures-channel@0.3.31
	futures-core@0.3.31
	futures-executor@0.3.31
	futures-io@0.3.31
	futures-macro@0.3.31
	futures-task@0.3.31
	futures-util@0.3.31
	gdk@0.18.2
	gdk-pixbuf@0.18.5
	gdk-pixbuf-sys@0.18.0
	gdk-sys@0.18.2
	getrandom@0.2.15
	gio@0.18.4
	gio-sys@0.18.1
	glib@0.18.5
	glib-macros@0.18.5
	glib-sys@0.18.1
	gobject-sys@0.18.0
	gtk@0.18.2
	gtk-sys@0.18.2
	gtk3-macros@0.18.2
	hashbrown@0.15.2
	hashbrown@0.9.1
	heck@0.4.1
	heck@0.5.0
	indexmap@2.7.1
	ini_core@0.2.0
	itertools@0.14.0
	itoa@1.0.15
	libc@0.2.170
	libredox@0.1.3
	linicon@2.3.0
	linicon-theme@1.2.0
	memchr@2.7.4
	memmap2@0.5.10
	memoffset@0.9.1
	minimal-lexical@0.2.1
	niri-ipc@25.2.0
	nix@0.29.0
	nom@7.1.3
	once_cell@1.20.3
	option-ext@0.2.0
	ordered-multimap@0.3.1
	pango@0.18.3
	pango-sys@0.18.0
	parking@2.2.1
	pin-project-lite@0.2.16
	pin-utils@0.1.0
	pkg-config@0.3.32
	ppv-lite86@0.2.20
	proc-macro-crate@1.3.1
	proc-macro-crate@2.0.2
	proc-macro-error@1.0.4
	proc-macro-error-attr@1.0.4
	proc-macro2@1.0.94
	quote@1.0.39
	rand@0.8.5
	rand_chacha@0.3.1
	rand_core@0.6.4
	redox_users@0.4.6
	regex@1.11.1
	regex-automata@0.4.9
	regex-syntax@0.8.5
	rust-ini@0.17.0
	rustc_version@0.4.1
	ryu@1.0.20
	semver@1.0.26
	serde@1.0.218
	serde_derive@1.0.218
	serde_json@1.0.140
	serde_jsonc@1.0.108
	serde_spanned@0.6.8
	slab@0.4.9
	smallvec@1.14.0
	syn@1.0.109
	syn@2.0.99
	system-deps@6.2.2
	target-lexicon@0.12.16
	thiserror@1.0.69
	thiserror@2.0.12
	thiserror-impl@1.0.69
	thiserror-impl@2.0.12
	toml@0.8.2
	toml_datetime@0.6.3
	toml_edit@0.19.15
	toml_edit@0.20.2
	tracing@0.1.41
	tracing-attributes@0.1.28
	tracing-core@0.1.33
	unicode-ident@1.0.18
	version-compare@0.2.0
	version_check@0.9.5
	wasi@0.11.0+wasi-snapshot-preview1
	waybar-cffi@0.1.0
	waybar-cffi-sys@0.1.0
	winapi@0.3.9
	winapi-i686-pc-windows-gnu@0.4.0
	winapi-x86_64-pc-windows-gnu@0.4.0
	windows-sys@0.48.0
	windows-targets@0.48.5
	windows_aarch64_gnullvm@0.48.5
	windows_aarch64_msvc@0.48.5
	windows_i686_gnu@0.48.5
	windows_i686_msvc@0.48.5
	windows_x86_64_gnu@0.48.5
	windows_x86_64_gnullvm@0.48.5
	windows_x86_64_msvc@0.48.5
	winnow@0.5.40
	xdg@2.5.2
	zerocopy@0.7.35
	zerocopy-derive@0.7.35
"

inherit cargo

DESCRIPTION="Task bar module of Waybar for the niri compositor"
HOMEPAGE="https://github.com/LawnGnome/niri-taskbar"
SRC_URI="
	https://github.com/LawnGnome/niri-taskbar/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
	${CARGO_CRATE_URIS}
"

LICENSE="MIT"
# Dependent crate licenses
LICENSE+=" Apache-2.0 Apache-2.0-with-LLVM-exceptions GPL-3+ MPL-2.0 Unicode-3.0"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	dev-libs/glib:2
	x11-libs/cairo
	x11-libs/gdk-pixbuf:2
	x11-libs/gtk+:3
	x11-libs/pango
"
RDEPEND="${DEPEND}
	gui-apps/waybar
"
BDEPEND="
	virtual/pkgconfig
"

QA_FLAGS_IGNORED="usr/bin/.*"

src_install() {
	exeinto /usr/lib/waybar
	doexe "$(cargo_target_dir)"/libniri_taskbar.so
	einstalldocs
}
