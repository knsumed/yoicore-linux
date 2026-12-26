# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

RUST_MIN_VER="1.74.0"

CRATES="
	aho-corasick@1.1.3
	anes@0.1.6
	anstream@0.6.15
	anstyle@1.0.8
	anstyle-parse@0.2.5
	anstyle-query@1.1.1
	anstyle-wincon@3.0.4
	assert_hex@0.4.1
	autocfg@1.3.0
	bindgen@0.66.1
	bitflags@2.6.0
	bumpalo@3.16.0
	byteorder@1.5.0
	cast@0.3.0
	cc@1.1.15
	cexpr@0.6.0
	cfg-if@1.0.0
	ciborium@0.2.2
	ciborium-io@0.2.2
	ciborium-ll@0.2.2
	clang-sys@1.8.1
	clap@4.5.16
	clap_builder@4.5.15
	clap_derive@4.5.13
	clap_lex@0.7.2
	colorchoice@1.0.2
	criterion@0.5.1
	criterion-plot@0.5.0
	crossbeam-deque@0.8.5
	crossbeam-epoch@0.9.18
	crossbeam-utils@0.8.20
	crunchy@0.2.2
	either@1.13.0
	equivalent@1.0.1
	errno@0.3.9
	glob@0.3.1
	half@2.4.1
	hashbrown@0.14.5
	heck@0.5.0
	hermit-abi@0.4.0
	hex@0.4.3
	hexlit@0.5.5
	indexmap@2.5.0
	is-terminal@0.4.13
	is_terminal_polyfill@1.70.1
	itertools@0.10.5
	itoa@1.0.11
	js-sys@0.3.70
	lazy_static@1.5.0
	lazycell@1.3.0
	libc@0.2.158
	libloading@0.8.5
	linux-raw-sys@0.4.14
	log@0.4.22
	memchr@2.7.4
	minimal-lexical@0.2.1
	nom@7.1.3
	num-complex@0.4.6
	num-traits@0.2.19
	once_cell@1.19.0
	oorandom@11.1.4
	peeking_take_while@0.1.2
	pkg-config@0.3.30
	plotters@0.3.6
	plotters-backend@0.3.6
	plotters-svg@0.3.6
	proc-macro2@1.0.86
	quote@1.0.37
	rayon@1.10.0
	rayon-core@1.12.1
	regex@1.10.6
	regex-automata@0.4.7
	regex-syntax@0.8.4
	rustc-hash@1.1.0
	rustix@0.38.35
	ryu@1.0.18
	same-file@1.0.6
	serde@1.0.209
	serde_derive@1.0.209
	serde_json@1.0.127
	serde_spanned@0.6.7
	shlex@1.3.0
	soapysdr@0.4.0
	soapysdr-sys@0.7.5
	strsim@0.11.1
	syn@2.0.77
	terminal_size@0.3.0
	tinytemplate@1.2.1
	toml@0.8.19
	toml_datetime@0.6.8
	toml_edit@0.22.20
	unicode-ident@1.0.12
	utf8parse@0.2.2
	walkdir@2.5.0
	wasm-bindgen@0.2.93
	wasm-bindgen-backend@0.2.93
	wasm-bindgen-macro@0.2.93
	wasm-bindgen-macro-support@0.2.93
	wasm-bindgen-shared@0.2.93
	web-sys@0.3.70
	winapi-util@0.1.9
	windows-sys@0.48.0
	windows-sys@0.52.0
	windows-sys@0.59.0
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
	winnow@0.6.18
"

inherit cargo

DESCRIPTION="Demodulate ADS-B signal from a SDR device"
HOMEPAGE="https://github.com/rsadsb/dump1090_rs"
SRC_URI="
	https://github.com/rsadsb/dump1090_rs/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
	${CARGO_CRATE_URIS}
"

LICENSE="GPL-2"
# Dependent crate licenses
LICENSE+=" Apache-2.0 BSD ISC MIT Unicode-DFS-2016"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	net-wireless/soapysdr
"
RDEPEND="${DEPEND}"

QA_FLAGS_IGNORED="usr/bin/.*"

src_install() {
	cargo_src_install --path dump1090_rs
	einstalldocs
}
