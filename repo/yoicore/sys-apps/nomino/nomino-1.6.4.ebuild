# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

RUST_MIN_VER="1.88.0"

CRATES="
	aho-corasick@1.1.3
	anstream@0.6.20
	anstyle@1.0.11
	anstyle-parse@0.2.7
	anstyle-query@1.1.4
	anstyle-wincon@3.0.10
	anyhow@1.0.98
	assert_cmd@2.0.17
	bitflags@2.9.1
	bstr@1.12.0
	cfg-if@1.0.1
	clap@4.5.43
	clap_builder@4.5.43
	clap_derive@4.5.41
	clap_lex@0.7.5
	colorchoice@1.0.4
	colored@3.0.0
	csv@1.3.1
	csv-core@0.1.12
	difflib@0.4.0
	dirs-next@2.0.0
	dirs-sys-next@0.1.2
	doc-comment@0.3.3
	encode_unicode@1.0.0
	errno@0.3.13
	fastrand@2.3.0
	getrandom@0.2.16
	getrandom@0.3.3
	heck@0.5.0
	hermit-abi@0.5.2
	is-terminal@0.4.16
	is_terminal_polyfill@1.70.1
	itoa@1.0.15
	lazy_static@1.5.0
	libc@0.2.174
	libredox@0.1.9
	linux-raw-sys@0.9.4
	memchr@2.7.5
	natord@1.0.9
	once_cell@1.21.3
	once_cell_polyfill@1.70.1
	predicates@3.1.3
	predicates-core@1.0.9
	predicates-tree@1.0.12
	prettytable-rs@0.10.0
	proc-macro2@1.0.95
	quote@1.0.40
	r-efi@5.3.0
	redox_users@0.4.6
	regex@1.11.1
	regex-automata@0.4.9
	regex-syntax@0.8.5
	rustix@1.0.8
	rustversion@1.0.21
	ryu@1.0.20
	same-file@1.0.6
	serde@1.0.219
	serde_derive@1.0.219
	serde_json@1.0.142
	strsim@0.11.1
	syn@2.0.104
	tempfile@3.20.0
	term@0.7.0
	termtree@0.5.1
	thiserror@1.0.69
	thiserror-impl@1.0.69
	unicode-ident@1.0.18
	unicode-width@0.1.14
	utf8parse@0.2.2
	wait-timeout@0.2.1
	walkdir@2.5.0
	wasi@0.11.1+wasi-snapshot-preview1
	wasi@0.14.2+wasi-0.2.4
	winapi@0.3.9
	winapi-i686-pc-windows-gnu@0.4.0
	winapi-util@0.1.9
	winapi-x86_64-pc-windows-gnu@0.4.0
	windows-link@0.1.3
	windows-sys@0.59.0
	windows-sys@0.60.2
	windows-targets@0.52.6
	windows-targets@0.53.3
	windows_aarch64_gnullvm@0.52.6
	windows_aarch64_gnullvm@0.53.0
	windows_aarch64_msvc@0.52.6
	windows_aarch64_msvc@0.53.0
	windows_i686_gnu@0.52.6
	windows_i686_gnu@0.53.0
	windows_i686_gnullvm@0.52.6
	windows_i686_gnullvm@0.53.0
	windows_i686_msvc@0.52.6
	windows_i686_msvc@0.53.0
	windows_x86_64_gnu@0.52.6
	windows_x86_64_gnu@0.53.0
	windows_x86_64_gnullvm@0.52.6
	windows_x86_64_gnullvm@0.53.0
	windows_x86_64_msvc@0.52.6
	windows_x86_64_msvc@0.53.0
	wit-bindgen-rt@0.39.0
"

inherit cargo

DESCRIPTION="Batch rename utility for developers"
HOMEPAGE="https://github.com/yaa110/nomino"
SRC_URI="
	https://github.com/yaa110/nomino/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz
	${CARGO_CRATE_URIS}
"

LICENSE="|| ( Apache-2.0 MIT )"
# Dependent crate licenses
LICENSE+=" BSD MPL-2.0 Unicode-3.0"
SLOT="0"
KEYWORDS="amd64"

QA_FLAGS_IGNORED="usr/bin/.*"
