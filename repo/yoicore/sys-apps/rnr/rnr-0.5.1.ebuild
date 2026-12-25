# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

RUST_MIN_VER="1.85.0"

CRATES="
	aho-corasick@1.1.4
	android_system_properties@0.1.5
	ansi_term@0.11.0
	anstream@0.6.21
	anstyle@1.0.13
	anstyle-parse@0.2.7
	anstyle-query@1.1.5
	anstyle-wincon@3.0.11
	any_ascii@0.3.3
	anyhow@1.0.100
	autocfg@1.5.0
	bitflags@2.10.0
	bumpalo@3.19.0
	cc@1.2.49
	cfg-if@1.0.4
	chrono@0.4.42
	clap@4.5.53
	clap_builder@4.5.53
	clap_complete@4.5.61
	clap_derive@4.5.49
	clap_lex@0.7.6
	clap_mangen@0.2.31
	colorchoice@1.0.4
	core-foundation-sys@0.8.7
	crossbeam-deque@0.8.6
	crossbeam-epoch@0.9.18
	crossbeam-utils@0.8.21
	difference@2.0.0
	either@1.15.0
	errno@0.3.14
	fastrand@2.3.0
	find-msvc-tools@0.1.5
	getrandom@0.3.4
	heck@0.5.0
	iana-time-zone@0.1.64
	iana-time-zone-haiku@0.1.2
	is_terminal_polyfill@1.70.2
	itoa@1.0.15
	js-sys@0.3.83
	libc@0.2.178
	linux-raw-sys@0.11.0
	log@0.4.29
	memchr@2.7.6
	num-traits@0.2.19
	once_cell@1.21.3
	once_cell_polyfill@1.70.2
	path_abs@0.4.1
	proc-macro2@1.0.103
	quote@1.0.42
	r-efi@5.3.0
	rayon@1.11.0
	rayon-core@1.13.0
	regex@1.12.2
	regex-automata@0.4.13
	regex-syntax@0.8.8
	roff@0.2.2
	rustix@1.1.2
	rustversion@1.0.22
	ryu@1.0.20
	same-file@1.0.6
	serde@1.0.228
	serde_core@1.0.228
	serde_derive@1.0.228
	serde_json@1.0.145
	shlex@1.3.0
	std_prelude@0.2.12
	stfu8@0.2.7
	strsim@0.11.1
	syn@2.0.111
	tempfile@3.23.0
	unicode-ident@1.0.22
	utf8parse@0.2.2
	walkdir@2.5.0
	wasip2@1.0.1+wasi-0.2.4
	wasm-bindgen@0.2.106
	wasm-bindgen-macro@0.2.106
	wasm-bindgen-macro-support@0.2.106
	wasm-bindgen-shared@0.2.106
	winapi@0.3.9
	winapi-i686-pc-windows-gnu@0.4.0
	winapi-util@0.1.11
	winapi-x86_64-pc-windows-gnu@0.4.0
	windows-core@0.62.2
	windows-implement@0.60.2
	windows-interface@0.59.3
	windows-link@0.2.1
	windows-result@0.4.1
	windows-strings@0.5.1
	windows-sys@0.61.2
	wit-bindgen@0.46.0
"

inherit cargo

DESCRIPTION="Rename files and directories with regular expressions"
HOMEPAGE="https://github.com/ismaelgv/rnr"
SRC_URI="
	https://github.com/ismaelgv/rnr/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
	${CARGO_CRATE_URIS}
"

LICENSE="MIT"
# Dependent crate licenses
LICENSE+=" Apache-2.0 ISC Unicode-3.0"
SLOT="0"
KEYWORDS="amd64"

QA_FLAGS_IGNORED="usr/bin/.*"
