# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

RUST_MIN_VER="1.82.0"

CRATES="
	anstream@1.0.0
	anstyle@1.0.14
	anstyle-parse@1.0.0
	anstyle-query@1.1.5
	anstyle-wincon@3.0.11
	bitflags@2.13.2
	bstr@1.14.0
	clap@4.6.8
	clap_builder@4.6.7
	clap_derive@4.6.8
	clap_lex@1.1.2
	colorchoice@1.0.5
	console@0.15.11
	encode_unicode@1.0.0
	equivalent@1.0.3
	errno@0.3.15
	glob@0.3.4
	hashbrown@0.17.1
	heck@0.5.0
	indexmap@2.14.2
	is_terminal_polyfill@1.70.2
	itoa@1.0.19
	libc@0.2.191
	linux-raw-sys@0.12.1
	memchr@2.8.3
	once_cell@1.21.4
	once_cell_polyfill@1.70.2
	proc-macro2@1.0.107
	quote@1.0.47
	regex-automata@0.4.19
	rustix@1.1.6
	serde@1.0.229
	serde_core@1.0.229
	serde_derive@1.0.229
	serde_json@1.0.154
	similar@2.7.0
	similar-asserts@1.7.0
	strsim@0.11.1
	syn@3.0.10
	termcolor@1.4.1
	terminal_size@0.4.4
	toml_datetime@1.1.3+spec-1.1.0
	toml_edit@0.25.19+spec-1.1.0
	toml_parser@1.1.5+spec-1.1.0
	toml_writer@1.2.0+spec-1.1.0
	unicode-ident@1.0.27
	unicode-segmentation@1.13.3
	utf8parse@0.2.2
	winapi-util@0.1.11
	windows-link@0.2.1
	windows-sys@0.59.0
	windows-sys@0.61.2
	windows-targets@0.52.6
	windows_aarch64_gnullvm@0.52.6
	windows_aarch64_msvc@0.52.6
	windows_i686_gnu@0.52.6
	windows_i686_gnullvm@0.52.6
	windows_i686_msvc@0.52.6
	windows_x86_64_gnu@0.52.6
	windows_x86_64_gnullvm@0.52.6
	windows_x86_64_msvc@0.52.6
	winnow@1.0.5
	zmij@1.0.23
"

inherit cargo

DESCRIPTION="Check if tables and items in a .toml file are lexically sorted"
HOMEPAGE="https://github.com/DevinR528/cargo-sort"
SRC_URI="
	https://github.com/DevinR528/cargo-sort/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
	${CARGO_CRATE_URIS}
"

LICENSE="|| ( Apache-2.0 MIT )"
# Dependent crate licenses
LICENSE+=" Apache-2.0 MIT Unicode-3.0"
SLOT="0"
KEYWORDS="amd64"

QA_FLAGS_IGNORED="usr/bin/.*"
