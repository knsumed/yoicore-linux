# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

RUST_MIN_VER="1.82.0"

CRATES="
	anes@0.1.6
	anstream@0.6.21
	anstyle@1.0.13
	anstyle-parse@0.2.7
	anstyle-query@1.1.5
	anstyle-wincon@3.0.11
	atty@0.2.14
	autocfg@1.1.0
	bitflags@1.3.2
	bumpalo@3.15.4
	cast@0.3.0
	cc@1.0.90
	cfg-if@1.0.0
	ciborium@0.2.2
	ciborium-io@0.2.2
	ciborium-ll@0.2.2
	clap@3.2.25
	clap@4.5.53
	clap_builder@4.5.53
	clap_derive@4.5.49
	clap_lex@0.2.4
	clap_lex@0.7.6
	colorchoice@1.0.4
	criterion@0.4.0
	criterion-plot@0.5.0
	crunchy@0.2.2
	either@1.10.0
	form_urlencoded@1.2.1
	git2@0.14.2
	half@2.2.1
	hashbrown@0.12.3
	heck@0.5.0
	hermit-abi@0.1.19
	idna@0.5.0
	indexmap@1.9.3
	is_terminal_polyfill@1.70.2
	itertools@0.10.5
	itoa@1.0.10
	jobserver@0.1.28
	js-sys@0.3.69
	lazy_static@1.4.0
	libc@0.2.153
	libgit2-sys@0.13.2+1.4.2
	libz-sys@1.1.15
	log@0.4.21
	num-traits@0.2.18
	once_cell@1.17.2
	once_cell_polyfill@1.70.2
	oorandom@11.1.3
	os_str_bytes@6.6.1
	percent-encoding@2.3.1
	pkg-config@0.3.30
	proc-macro2@1.0.79
	quote@1.0.35
	regex@1.8.4
	regex-syntax@0.7.2
	ryu@1.0.17
	same-file@1.0.6
	serde@1.0.197
	serde_derive@1.0.197
	serde_json@1.0.114
	strsim@0.11.1
	syn@2.0.53
	textwrap@0.16.1
	tinytemplate@1.2.1
	tinyvec@1.6.0
	tinyvec_macros@0.1.1
	unicode-bidi@0.3.15
	unicode-ident@1.0.12
	unicode-normalization@0.1.23
	url@2.5.0
	utf8parse@0.2.2
	vcpkg@0.2.15
	walkdir@2.5.0
	wasm-bindgen@0.2.92
	wasm-bindgen-backend@0.2.92
	wasm-bindgen-macro@0.2.92
	wasm-bindgen-macro-support@0.2.92
	wasm-bindgen-shared@0.2.92
	web-sys@0.3.69
	winapi@0.3.9
	winapi-i686-pc-windows-gnu@0.4.0
	winapi-util@0.1.6
	winapi-x86_64-pc-windows-gnu@0.4.0
	windows-link@0.2.1
	windows-sys@0.61.2
"

inherit cargo

DESCRIPTION="a pull parser Rust library for the Djot markup language"
HOMEPAGE="https://github.com/hellux/jotdown"
SRC_URI="
	https://github.com/hellux/jotdown/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz
	${CARGO_CRATE_URIS}
"

LICENSE="MIT"
# Dependent crate licenses
LICENSE+=" Apache-2.0 Unicode-DFS-2016"
SLOT="0"
KEYWORDS="amd64"

QA_FLAGS_IGNORED="usr/bin/.*"
