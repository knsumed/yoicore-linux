# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

RUST_MIN_VER="1.75.0"

CRATES="
	addr2line@0.24.2
	adler2@2.0.0
	ahash@0.8.11
	aho-corasick@1.1.3
	anstream@0.6.18
	anstyle@1.0.10
	anstyle-parse@0.2.6
	anstyle-query@1.1.2
	anstyle-wincon@3.0.7
	anyhow@1.0.95
	assert_cmd@2.0.16
	autocfg@1.4.0
	backtrace@0.3.74
	bitflags@1.3.2
	bitflags@2.8.0
	bstr@1.11.3
	bytes@1.9.0
	cc@1.2.11
	cfg-if@1.0.0
	cfg_aliases@0.2.1
	clap@4.5.27
	clap_builder@4.5.27
	clap_complete@4.5.44
	clap_derive@4.5.24
	clap_lex@0.7.4
	clap_mangen@0.2.26
	colorchoice@1.0.3
	ctrlc@3.4.5
	derive_more@0.99.18
	difflib@0.4.0
	doc-comment@0.3.3
	equivalent@1.0.1
	gimli@0.31.1
	hashbrown@0.15.2
	heck@0.5.0
	hyprland@0.4.0-alpha.3
	hyprland-macros@0.4.0-beta.2
	indexmap@2.7.1
	is_terminal_polyfill@1.70.1
	itoa@1.0.14
	libc@0.2.169
	memchr@2.7.4
	memoffset@0.6.5
	miniz_oxide@0.8.3
	mio@1.0.3
	nix@0.23.2
	nix@0.29.0
	num-traits@0.2.19
	object@0.36.7
	once_cell@1.20.2
	paste@1.0.15
	pin-project-lite@0.2.16
	predicates@3.1.3
	predicates-core@1.0.9
	predicates-tree@1.0.12
	proc-macro2@1.0.93
	quote@1.0.38
	regex@1.11.1
	regex-automata@0.4.9
	regex-syntax@0.8.5
	roff@0.2.2
	rustc-demangle@0.1.24
	rustympkglib@0.1.1
	ryu@1.0.19
	semver@1.0.25
	serde@1.0.217
	serde_derive@1.0.217
	serde_json@1.0.138
	serde_repr@0.1.19
	serde_spanned@0.6.8
	shlex@1.3.0
	single-instance@0.3.3
	socket2@0.5.8
	strsim@0.11.1
	syn@2.0.96
	termtree@0.5.1
	thiserror@1.0.69
	thiserror-impl@1.0.69
	tokio@1.43.0
	tokio-macros@2.5.0
	toml@0.8.19
	toml_datetime@0.6.8
	toml_edit@0.22.23
	tree-sitter@0.19.5
	tree-sitter-bash@0.19.0
	unicode-ident@1.0.16
	utf8parse@0.2.2
	version_check@0.9.5
	wait-timeout@0.2.0
	wasi@0.11.0+wasi-snapshot-preview1
	widestring@0.4.3
	winapi@0.3.9
	winapi-i686-pc-windows-gnu@0.4.0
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
	winnow@0.7.0
	zerocopy@0.7.35
	zerocopy-derive@0.7.35
"

inherit cargo

DESCRIPTION="Dim inactive windows in Hyprland when switching"
HOMEPAGE="https://github.com/donovanglover/hyprdim"
SRC_URI="
	https://github.com/donovanglover/hyprdim/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz
	${CARGO_CRATE_URIS}
"

LICENSE="GPL-3+"
# Dependent crate licenses
LICENSE+=" Apache-2.0 MIT Unicode-3.0"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	gui-wm/hyprland
"

QA_FLAGS_IGNORED="usr/bin/.*"
