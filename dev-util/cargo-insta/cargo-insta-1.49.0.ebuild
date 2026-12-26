# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8


CRATES="
	aho-corasick@0.7.19
	bitflags@1.3.2
	bitflags@2.10.0
	block-buffer@0.10.3
	bstr@0.2.17
	bstr@1.10.0
	camino@1.1.6
	cargo-platform@0.1.3
	cargo_metadata@0.18.0
	cfg-if@1.0.0
	clap@4.1.14
	clap_builder@4.1.14
	clap_derive@4.1.14
	clap_lex@0.4.1
	console@0.15.4
	console@0.16.0
	cpufeatures@0.2.5
	crossbeam-utils@0.8.11
	crypto-common@0.1.6
	csv@1.1.6
	csv-core@0.1.11
	digest@0.10.7
	either@1.13.0
	encode_unicode@0.3.6
	encode_unicode@1.0.0
	equivalent@1.0.1
	errno@0.3.14
	fastrand@2.5.0
	fnv@1.0.7
	generic-array@0.14.6
	getrandom@0.2.7
	getrandom@0.3.4
	globset@0.4.9
	hashbrown@0.16.1
	heck@0.4.1
	hermit-abi@0.3.9
	ignore@0.4.18
	indexmap@2.12.1
	is-docker@0.2.0
	is-terminal@0.4.12
	is-wsl@0.4.0
	itertools@0.10.5
	itoa@0.4.8
	itoa@1.0.3
	lazy_static@1.4.0
	libc@0.2.189
	linux-raw-sys@0.12.1
	log@0.4.17
	memchr@2.7.4
	once_cell@1.20.2
	open@5.3.0
	os_pipe@1.2.1
	pathdiff@0.2.3
	pest@2.7.11
	pest_derive@2.7.11
	pest_generator@2.7.11
	pest_meta@2.7.11
	proc-macro2@1.0.94
	quote@1.0.36
	r-efi@5.3.0
	regex@1.6.0
	regex-automata@0.1.10
	regex-automata@0.4.7
	regex-syntax@0.6.27
	ron@0.12.0
	rust-strings@0.6.0
	rustc_version@0.4.0
	rustix@1.1.4
	ryu@1.0.11
	same-file@1.0.6
	semver@1.0.19
	serde@1.0.228
	serde_core@1.0.228
	serde_derive@1.0.228
	serde_json@1.0.85
	serde_spanned@1.0.4
	sha2@0.10.8
	similar@2.6.0
	similar-asserts@1.5.0
	strip-ansi-escapes@0.2.1
	strsim@0.10.0
	syn@2.0.100
	tempfile@3.27.0
	termcolor@1.4.1
	thiserror@1.0.40
	thiserror-impl@1.0.40
	thread_local@1.1.4
	toml_datetime@1.0.0+spec-1.1.0
	toml_edit@0.25.4+spec-1.1.0
	toml_parser@1.0.9+spec-1.1.0
	toml_writer@1.0.6+spec-1.1.0
	typeid@1.0.3
	typenum@1.15.0
	ucd-trie@0.1.5
	unicode-ident@1.0.4
	unicode-segmentation@1.10.0
	unicode-width@0.2.2
	uuid@1.1.2
	version_check@0.9.4
	vte@0.14.1
	walkdir@2.3.2
	wasi@0.11.0+wasi-snapshot-preview1
	wasip2@1.0.4+wasi-0.2.12
	winapi@0.3.9
	winapi-i686-pc-windows-gnu@0.4.0
	winapi-util@0.1.5
	winapi-x86_64-pc-windows-gnu@0.4.0
	windows-link@0.2.1
	windows-sys@0.42.0
	windows-sys@0.52.0
	windows-sys@0.59.0
	windows-sys@0.60.2
	windows-targets@0.52.6
	windows-targets@0.53.5
	windows_aarch64_gnullvm@0.42.2
	windows_aarch64_gnullvm@0.52.6
	windows_aarch64_gnullvm@0.53.1
	windows_aarch64_msvc@0.42.2
	windows_aarch64_msvc@0.52.6
	windows_aarch64_msvc@0.53.1
	windows_i686_gnu@0.42.2
	windows_i686_gnu@0.52.6
	windows_i686_gnu@0.53.1
	windows_i686_gnullvm@0.52.6
	windows_i686_gnullvm@0.53.1
	windows_i686_msvc@0.42.2
	windows_i686_msvc@0.52.6
	windows_i686_msvc@0.53.1
	windows_x86_64_gnu@0.42.2
	windows_x86_64_gnu@0.52.6
	windows_x86_64_gnu@0.53.1
	windows_x86_64_gnullvm@0.42.2
	windows_x86_64_gnullvm@0.52.6
	windows_x86_64_gnullvm@0.53.1
	windows_x86_64_msvc@0.42.2
	windows_x86_64_msvc@0.52.6
	windows_x86_64_msvc@0.53.1
	winnow@0.7.13
	wit-bindgen@0.57.1
"

inherit cargo

DESCRIPTION="Cargo plugin for snapshot testing in Rust"
HOMEPAGE="https://github.com/mitsuhiko/insta"
SRC_URI="
	https://github.com/mitsuhiko/insta/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz
	${CARGO_CRATE_URIS}
"
S="${WORKDIR}/insta-${PV}"

LICENSE="Apache-2.0"
# Dependent crate licenses
LICENSE+=" MIT Unicode-DFS-2016"
SLOT="0"
KEYWORDS="amd64"

QA_FLAGS_IGNORED="usr/bin/.*"

src_compile() {
	cargo_src_compile --package cargo-insta
}

src_install() {
	cargo_src_install --path cargo-insta
	einstalldocs
}
