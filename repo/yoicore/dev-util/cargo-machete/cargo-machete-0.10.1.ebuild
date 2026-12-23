# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

RUST_MIN_VER="1.85.0"

CRATES="
	aho-corasick@1.1.5
	anyhow@1.0.104
	argh@0.1.19
	argh_derive@0.1.19
	argh_shared@0.1.19
	bstr@1.13.1
	camino@1.2.6
	cargo-platform@0.3.3
	cargo_metadata@0.23.1
	cargo_toml@1.0.1
	cc@1.11.2
	cfg-if@1.0.5
	core_detect@1.0.0
	crossbeam-deque@0.8.8
	crossbeam-epoch@0.9.21
	crossbeam-utils@0.8.23
	either@1.19.0
	encoding_rs@0.8.44
	encoding_rs_io@0.1.8
	env_logger@0.10.2
	equivalent@1.0.3
	find-msvc-tools@0.1.15
	globset@0.4.21
	grep@0.4.1
	grep-cli@0.1.12
	grep-matcher@0.1.9
	grep-printer@0.3.1
	grep-regex@0.1.14
	grep-searcher@0.1.17
	hashbrown@0.17.1
	hermit-abi@0.5.3
	humantime@2.4.0
	ignore@0.4.34
	indexmap@2.14.2
	is-terminal@0.4.17
	itoa@1.0.19
	libc@0.2.191
	log@0.4.35
	memchr@2.8.3
	memmap2@0.9.12
	multiversion_no_op@1.0.0
	pretty_env_logger@0.5.0
	proc-macro2@1.0.107
	quote@1.0.47
	rayon@1.12.0
	rayon-core@1.13.0
	regex@1.13.1
	regex-automata@0.4.18
	regex-syntax@0.8.11
	rustversion@1.0.23
	same-file@1.0.6
	scopeguard@1.2.0
	semver@1.0.28
	serde@1.0.229
	serde_core@1.0.229
	serde_derive@1.0.229
	serde_json@1.0.154
	serde_spanned@1.1.3
	shlex@2.0.1
	simdutf8@0.1.5
	syn@2.0.119
	syn@3.0.10
	termcolor@1.4.1
	thiserror@2.0.21
	thiserror-impl@2.0.21
	tikv-jemalloc-sys@0.7.1+5.3.1-0-g81034ce1f1373e37dc865038e1bc8eeecf559ce8
	tikv-jemallocator@0.7.0
	toml@1.2.1+spec-1.1.0
	toml_datetime@1.1.3+spec-1.1.0
	toml_edit@0.25.19+spec-1.1.0
	toml_parser@1.1.5+spec-1.1.0
	toml_writer@1.2.0+spec-1.1.0
	unicode-ident@1.0.27
	walkdir@2.5.0
	winapi-util@0.1.11
	windows-link@0.2.1
	windows-sys@0.61.2
	winnow@1.0.5
	zmij@1.0.23
"

inherit cargo

DESCRIPTION="Find unused Rust dependencies"
HOMEPAGE="https://github.com/bnjbvr/cargo-machete"
SRC_URI="
	https://github.com/bnjbvr/cargo-machete/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
	${CARGO_CRATE_URIS}
"

LICENSE="MIT"
# Dependent crate licenses
LICENSE+=" Apache-2.0 BSD MIT"
SLOT="0"
KEYWORDS="amd64"

QA_FLAGS_IGNORED="usr/bin/.*"
