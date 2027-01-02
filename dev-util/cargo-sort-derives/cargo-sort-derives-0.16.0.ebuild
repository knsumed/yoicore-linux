# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

RUST_MIN_VER="1.96.0"

CRATES="
	aho-corasick@1.1.5
	anstream@1.0.1
	anstyle@1.0.15
	anstyle-parse@1.0.1
	anstyle-query@1.1.6
	anstyle-wincon@3.0.12
	assert_cmd@2.2.2
	assert_fs@1.1.4
	bitflags@2.13.2
	bstr@1.14.0
	cfg-if@1.0.5
	clap@4.6.10
	clap_builder@4.6.10
	clap_derive@4.6.9
	clap_lex@1.1.2
	colorchoice@1.0.6
	console@0.16.6
	core_detect@1.0.0
	crossbeam-deque@0.8.8
	crossbeam-epoch@0.9.21
	crossbeam-utils@0.8.23
	difflib@0.4.0
	dircpy@0.3.21
	encode_unicode@1.0.0
	encoding_rs@0.8.44
	encoding_rs_io@0.1.8
	equivalent@1.0.3
	errno@0.3.15
	fastrand@2.5.0
	futures-core@0.3.34
	futures-task@0.3.34
	futures-timer@3.0.4
	futures-util@0.3.34
	getrandom@0.4.3
	glob@0.3.4
	globset@0.4.22
	globwalk@0.9.1
	grep-matcher@0.1.10
	grep-regex@0.1.15
	grep-searcher@0.1.18
	hashbrown@0.17.2
	heck@0.5.0
	ignore@0.4.35
	indexmap@2.14.2
	is_terminal_polyfill@1.70.2
	libc@0.2.191
	linux-raw-sys@0.12.1
	log@0.4.35
	memchr@2.8.3
	memmap2@0.9.12
	multiversion_no_op@1.0.0
	once_cell@1.21.4
	once_cell_polyfill@1.70.2
	pin-project-lite@0.2.19
	predicates@3.1.4
	predicates-core@1.0.10
	predicates-tree@1.0.13
	proc-macro-crate@3.5.0
	proc-macro2@1.0.107
	quote@1.0.47
	r-efi@6.0.0
	regex@1.13.2
	regex-automata@0.4.19
	regex-syntax@0.8.12
	relative-path@1.9.3
	rstest@0.29.1
	rstest_macros@0.29.1
	rustc_version@0.4.1
	rustix@1.1.6
	rustversion@1.0.23
	same-file@1.0.6
	scopeguard@1.2.0
	semver@1.0.28
	serde@1.0.229
	serde_core@1.0.229
	serde_derive@1.0.229
	serde_spanned@1.1.3
	simdutf8@0.1.5
	similar@3.2.1
	strsim@0.11.1
	syn@3.0.10
	tempfile@3.27.0
	termtree@0.5.1
	toml@1.2.3+spec-1.1.0
	toml_datetime@1.1.3+spec-1.1.0
	toml_edit@0.25.21+spec-1.1.0
	toml_parser@1.1.7+spec-1.1.0
	toml_writer@1.2.0+spec-1.1.0
	unicode-ident@1.0.27
	unicode-width@0.2.3
	utf8parse@0.2.2
	wait-timeout@0.2.1
	walkdir@2.5.1
	winapi-util@0.1.11
	windows-link@0.101.0
	windows-link@0.2.1
	windows-sys@0.101.0
	windows-sys@0.61.2
	winnow@1.0.5
"

inherit cargo

DESCRIPTION="Cargo subcommand to sort derive attributes"
HOMEPAGE="https://github.com/lusingander/cargo-sort-derives"
SRC_URI="
	https://github.com/lusingander/cargo-sort-derives/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
	${CARGO_CRATE_URIS}
"

LICENSE="MIT"
# Dependent crate licenses
LICENSE+=" Apache-2.0 BSD Unicode-3.0"
SLOT="0"
KEYWORDS="amd64"

QA_FLAGS_IGNORED="usr/bin/.*"
