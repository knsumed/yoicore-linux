# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8


CRATES="
	adler2@2.0.1
	aho-corasick@1.1.4
	android_system_properties@0.1.5
	anstream@0.6.21
	anstyle@1.0.13
	anstyle-parse@0.2.7
	anstyle-query@1.1.5
	anstyle-wincon@3.0.11
	arrayvec@0.7.6
	autocfg@1.5.0
	bet@1.1.0
	bitflags@2.10.0
	bumpalo@3.19.0
	cc@1.2.48
	cfg-if@1.0.4
	cfg_aliases@0.2.1
	chrono@0.4.42
	clap@4.5.53
	clap-help@1.5.0
	clap_builder@4.5.53
	clap_derive@4.5.49
	clap_lex@0.7.6
	cli-log@2.1.0
	colorchoice@1.0.4
	convert_case@0.10.0
	coolor@1.1.0
	core-foundation-sys@0.8.7
	crc32fast@1.5.0
	crokey@1.3.0
	crokey-proc_macros@1.3.0
	crossbeam@0.8.4
	crossbeam-channel@0.5.15
	crossbeam-deque@0.8.6
	crossbeam-epoch@0.9.18
	crossbeam-queue@0.3.12
	crossbeam-utils@0.8.21
	crossterm@0.29.0
	crossterm_winapi@0.9.1
	derive_more@2.1.0
	derive_more-impl@2.1.0
	document-features@0.2.12
	either@1.15.0
	errno@0.3.14
	file-size@1.0.3
	find-msvc-tools@0.1.5
	flate2@1.1.5
	have@0.1.1
	heck@0.5.0
	iana-time-zone@0.1.64
	iana-time-zone-haiku@0.1.2
	is_terminal_polyfill@1.70.2
	itertools@0.13.0
	itoa@1.0.15
	js-sys@0.3.83
	lazy-regex@3.4.2
	lazy-regex-proc_macros@3.4.2
	libc@0.2.178
	linux-raw-sys@0.11.0
	litrs@1.0.0
	lock_api@0.4.14
	log@0.4.29
	memchr@2.7.6
	minimad@0.14.0
	miniz_oxide@0.8.9
	mio@1.1.0
	nix@0.29.0
	num-format@0.4.4
	num-traits@0.2.19
	once_cell@1.21.3
	once_cell_polyfill@1.70.2
	parking_lot@0.12.5
	parking_lot_core@0.9.12
	proc-macro2@1.0.103
	proc-status@0.1.1
	quote@1.0.42
	redox_syscall@0.5.18
	regex@1.12.2
	regex-automata@0.4.13
	regex-syntax@0.8.8
	rustc_version@0.4.1
	rustix@1.1.2
	rustversion@1.0.22
	scopeguard@1.2.0
	semver@1.0.27
	serde@1.0.228
	serde_core@1.0.228
	serde_derive@1.0.228
	shlex@1.3.0
	signal-hook@0.3.18
	signal-hook-mio@0.2.5
	signal-hook-registry@1.4.7
	simd-adler32@0.3.7
	smallvec@1.15.1
	strict@0.2.0
	strsim@0.11.1
	syn@2.0.111
	termimad@0.34.1
	terminal-light@1.8.0
	thiserror@1.0.69
	thiserror@2.0.17
	thiserror-impl@1.0.69
	thiserror-impl@2.0.17
	unicode-ident@1.0.22
	unicode-segmentation@1.12.0
	unicode-width@0.1.14
	utf8parse@0.2.2
	wasi@0.11.1+wasi-snapshot-preview1
	wasm-bindgen@0.2.106
	wasm-bindgen-macro@0.2.106
	wasm-bindgen-macro-support@0.2.106
	wasm-bindgen-shared@0.2.106
	winapi@0.3.9
	winapi-i686-pc-windows-gnu@0.4.0
	winapi-x86_64-pc-windows-gnu@0.4.0
	windows-core@0.62.2
	windows-implement@0.60.2
	windows-interface@0.59.3
	windows-link@0.2.1
	windows-result@0.4.1
	windows-strings@0.5.1
	windows-sys@0.61.2
	xterm-query@0.5.2
"

inherit cargo

DESCRIPTION="A nginx log explorer"
HOMEPAGE="https://github.com/Canop/rhit"
SRC_URI="
	https://github.com/Canop/rhit/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
	${CARGO_CRATE_URIS}
"

LICENSE="MIT"
# Dependent crate licenses
LICENSE+=" Unicode-3.0"
SLOT="0"
KEYWORDS="amd64"

QA_FLAGS_IGNORED="usr/bin/.*"
