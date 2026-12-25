# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

RUST_MIN_VER="1.74.0"

CRATES="
	addr2line@0.24.2
	adler2@2.0.0
	anstream@0.6.18
	anstyle@1.0.10
	anstyle-parse@0.2.6
	anstyle-query@1.1.2
	anstyle-wincon@3.0.6
	backtrace@0.3.74
	bitflags@2.6.0
	bytes@1.9.0
	cc@1.2.29
	cfg-if@1.0.0
	clap@4.5.39
	clap_builder@4.5.39
	clap_derive@4.5.32
	clap_lex@0.7.4
	colorchoice@1.0.3
	downcast-rs@1.2.1
	equivalent@1.0.1
	errno@0.3.10
	fastrand@2.3.0
	fixedbitset@0.4.2
	fnv@1.0.7
	getrandom@0.3.3
	gimli@0.31.1
	hashbrown@0.15.2
	heck@0.5.0
	indexmap@2.9.0
	is_terminal_polyfill@1.70.1
	libc@0.2.172
	linux-raw-sys@0.4.14
	linux-raw-sys@0.9.4
	log@0.4.27
	memchr@2.7.4
	minimal-lexical@0.2.1
	miniz_oxide@0.8.2
	mio@1.0.3
	nom@7.1.3
	object@0.36.7
	once_cell@1.20.2
	os_pipe@1.2.2
	petgraph@0.6.5
	pin-project-lite@0.2.16
	pkg-config@0.3.31
	proc-macro2@1.0.92
	quick-xml@0.37.5
	quote@1.0.37
	r-efi@5.2.0
	rustc-demangle@0.1.24
	rustix@0.38.44
	rustix@1.0.7
	serde@1.0.152
	serde_spanned@0.6.8
	shlex@1.3.0
	signal-hook-registry@1.4.2
	smallvec@1.13.2
	strsim@0.11.1
	syn@2.0.90
	tempfile@3.20.0
	thiserror@2.0.12
	thiserror-impl@2.0.12
	tokio@1.45.1
	tokio-macros@2.5.0
	toml@0.8.22
	toml_datetime@0.6.9
	toml_edit@0.22.26
	toml_write@0.1.1
	tree_magic_mini@3.1.6
	unicode-ident@1.0.6
	utf8parse@0.2.2
	wasi@0.11.0+wasi-snapshot-preview1
	wasi@0.14.2+wasi-0.2.4
	wayland-backend@0.3.10
	wayland-client@0.31.10
	wayland-clipboard-listener@0.5.0
	wayland-protocols@0.32.8
	wayland-protocols-wlr@0.3.8
	wayland-scanner@0.31.6
	wayland-sys@0.31.6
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
	winnow@0.7.10
	wit-bindgen-rt@0.39.0
	wl-clipboard-rs@0.9.2
	xdg@2.5.2
"

inherit cargo

DESCRIPTION="Clipboard history manager for Wayland compositors"
HOMEPAGE="https://github.com/bjesus/clapboard"
SRC_URI="
	https://github.com/bjesus/clapboard/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
	${CARGO_CRATE_URIS}
"

LICENSE="GPL-3"
# Dependent crate licenses
LICENSE+=" MIT Unicode-DFS-2016"
SLOT="0"
KEYWORDS="amd64"

QA_FLAGS_IGNORED="usr/bin/.*"
