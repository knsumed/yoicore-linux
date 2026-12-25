# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8


CRATES="
	aho-corasick@1.1.3
	anstream@0.6.15
	anstyle@1.0.8
	anstyle-parse@0.2.5
	anstyle-query@1.1.1
	anstyle-wincon@3.0.4
	anyhow@1.0.89
	bitflags@2.6.0
	camino@1.1.9
	cargo-platform@0.1.7
	cargo_metadata@0.18.1
	clap@4.4.18
	clap_builder@4.4.18
	clap_lex@0.6.0
	colorchoice@1.0.2
	equivalent@1.0.1
	errno@0.3.9
	hashbrown@0.15.0
	indexmap@2.6.0
	is_terminal_polyfill@1.70.1
	itoa@1.0.11
	libc@0.2.159
	linux-raw-sys@0.4.14
	memchr@2.7.4
	proc-macro2@1.0.87
	quote@1.0.37
	regex@1.11.0
	regex-automata@0.4.8
	regex-syntax@0.8.5
	rustc-cfg@0.5.0
	rustc-demangle@0.1.24
	rustc_version@0.4.1
	rustix@0.38.37
	ryu@1.0.18
	semver@1.0.23
	serde@1.0.210
	serde_derive@1.0.210
	serde_json@1.0.128
	serde_spanned@0.6.8
	strsim@0.10.0
	syn@2.0.79
	terminal_size@0.3.0
	thiserror@1.0.64
	thiserror-impl@1.0.64
	toml@0.8.19
	toml_datetime@0.6.8
	toml_edit@0.22.22
	unicode-ident@1.0.13
	utf8parse@0.2.2
	windows-sys@0.48.0
	windows-sys@0.52.0
	windows-targets@0.48.5
	windows-targets@0.52.6
	windows_aarch64_gnullvm@0.48.5
	windows_aarch64_gnullvm@0.52.6
	windows_aarch64_msvc@0.48.5
	windows_aarch64_msvc@0.52.6
	windows_i686_gnu@0.48.5
	windows_i686_gnu@0.52.6
	windows_i686_gnullvm@0.52.6
	windows_i686_msvc@0.48.5
	windows_i686_msvc@0.52.6
	windows_x86_64_gnu@0.48.5
	windows_x86_64_gnu@0.52.6
	windows_x86_64_gnullvm@0.48.5
	windows_x86_64_gnullvm@0.52.6
	windows_x86_64_msvc@0.48.5
	windows_x86_64_msvc@0.52.6
	winnow@0.6.20
"

inherit cargo

DESCRIPTION="Cargo subcommands to invoke the LLVM tools shipped with the Rust toolchain"
HOMEPAGE="https://github.com/rust-embedded/cargo-binutils"
SRC_URI="
	https://github.com/rust-embedded/cargo-binutils/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
	${CARGO_CRATE_URIS}
"

LICENSE="|| ( Apache-2.0 MIT )"
# Dependent crate licenses
LICENSE+=" Apache-2.0 MIT Unicode-DFS-2016"
SLOT="0"
KEYWORDS="amd64"

QA_FLAGS_IGNORED="usr/bin/.*"
