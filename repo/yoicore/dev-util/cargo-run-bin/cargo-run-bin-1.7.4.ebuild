# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8


CRATES="
	anstream@0.3.2
	anstyle@1.0.3
	anstyle-parse@0.2.1
	anstyle-query@1.0.0
	anstyle-wincon@1.0.2
	anyhow@1.0.40
	assert_cmd@2.0.12
	bitflags@2.4.0
	bstr@1.6.2
	cargo-husky@1.5.0
	cfg-if@1.0.0
	clap@4.3.19
	clap_builder@4.3.19
	clap_lex@0.5.1
	colorchoice@1.0.0
	console@0.15.7
	difflib@0.4.0
	doc-comment@0.3.3
	either@1.9.0
	encode_unicode@0.3.6
	equivalent@1.0.1
	errno@0.3.8
	hashbrown@0.14.0
	hermit-abi@0.3.3
	indexmap@2.0.0
	insta@1.31.0
	is-terminal@0.4.9
	itertools@0.11.0
	lazy_static@1.4.0
	libc@0.2.151
	linked-hash-map@0.5.6
	linux-raw-sys@0.4.12
	memchr@2.6.3
	once_cell@1.18.0
	predicates@3.0.4
	predicates-core@1.0.6
	predicates-tree@1.0.9
	proc-macro2@1.0.67
	quote@1.0.33
	regex-automata@0.3.8
	rustix@0.38.28
	rustversion@1.0.14
	serde@1.0.149
	serde_derive@1.0.149
	similar@2.2.1
	strsim@0.10.0
	syn@1.0.109
	termtree@0.4.1
	toml@0.5.9
	toml_datetime@0.6.3
	toml_edit@0.19.14
	unicode-ident@1.0.12
	utf8parse@0.2.1
	version_check@0.9.3
	wait-timeout@0.2.0
	which@4.4.0
	windows-sys@0.45.0
	windows-sys@0.48.0
	windows-sys@0.52.0
	windows-targets@0.42.2
	windows-targets@0.48.5
	windows-targets@0.52.0
	windows_aarch64_gnullvm@0.42.2
	windows_aarch64_gnullvm@0.48.5
	windows_aarch64_gnullvm@0.52.0
	windows_aarch64_msvc@0.42.2
	windows_aarch64_msvc@0.48.5
	windows_aarch64_msvc@0.52.0
	windows_i686_gnu@0.42.2
	windows_i686_gnu@0.48.5
	windows_i686_gnu@0.52.0
	windows_i686_msvc@0.42.2
	windows_i686_msvc@0.48.5
	windows_i686_msvc@0.52.0
	windows_x86_64_gnu@0.42.2
	windows_x86_64_gnu@0.48.5
	windows_x86_64_gnu@0.52.0
	windows_x86_64_gnullvm@0.42.2
	windows_x86_64_gnullvm@0.48.5
	windows_x86_64_gnullvm@0.52.0
	windows_x86_64_msvc@0.42.2
	windows_x86_64_msvc@0.48.5
	windows_x86_64_msvc@0.52.0
	winnow@0.5.15
	yaml-rust@0.4.5
"

inherit cargo

DESCRIPTION="Build, cache, and run CLI tools scoped in Cargo.toml"
HOMEPAGE="https://github.com/dustinblackman/cargo-run-bin"
SRC_URI="
	https://github.com/dustinblackman/cargo-run-bin/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
	${CARGO_CRATE_URIS}
"

LICENSE="MIT"
# Dependent crate licenses
LICENSE+=" Apache-2.0 Unicode-DFS-2016"
SLOT="0"
KEYWORDS="amd64"

QA_FLAGS_IGNORED="usr/bin/.*"
