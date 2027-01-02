# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

RUST_MIN_VER="1.89.0"

CRATES="
	addr2line@0.27.1
	adler2@2.0.1
	aho-corasick@1.1.5
	anstream@1.0.0
	anstyle@1.0.14
	anstyle-parse@1.0.0
	anstyle-query@1.1.5
	anstyle-wincon@3.0.11
	anyhow@1.0.104
	backtrace@0.3.77
	bitflags@1.3.2
	bitflags@2.13.2
	bstr@1.13.1
	cc@1.11.0
	cfg-if@1.0.5
	clap@4.6.7
	clap-verbosity-flag@3.0.4
	clap_builder@4.6.7
	clap_derive@4.6.7
	clap_lex@1.1.1
	colorchoice@1.0.5
	colorchoice-clap@1.0.8
	content_inspector@0.2.4
	convert_case@0.10.0
	defmt@1.2.0
	defmt-macros@1.2.0
	defmt-parser@1.1.0
	derive_more@2.1.1
	derive_more-impl@2.1.1
	dunce@1.0.5
	dyn-clone@1.0.20
	either@1.19.0
	env_filter@2.0.0
	env_logger@0.11.11
	equivalent@1.0.3
	errno@0.3.14
	fastrand@2.5.0
	filetime@0.2.29
	find-msvc-tools@0.1.15
	foldhash@0.2.0
	getrandom@0.4.3
	gimli@0.34.0
	git-conventional@1.1.0
	git2@0.21.0
	globset@0.4.21
	grep-cli@0.1.12
	hashbrown@0.17.1
	heck@0.5.0
	human-panic@2.0.8
	imperative@1.0.7
	indexmap@2.14.2
	is_terminal_polyfill@1.70.2
	itertools@0.15.0
	itoa@1.0.18
	jiff@0.2.39
	jiff-core@0.1.2
	jiff-static@0.2.39
	jobserver@0.1.35
	libc@0.2.191
	libgit2-sys@0.18.8+1.9.7
	libz-sys@1.1.31
	linux-raw-sys@0.12.1
	log@0.4.35
	memchr@2.8.3
	miniz_oxide@0.9.1
	normalize-line-endings@0.3.0
	ntapi@0.4.3
	objc2-core-foundation@0.3.2
	objc2-io-kit@0.3.2
	object@0.40.0
	once_cell@1.21.4
	once_cell_polyfill@1.70.2
	os_pipe@1.2.3
	phf@0.13.1
	phf_shared@0.13.1
	pkg-config@0.3.34
	portable-atomic@1.15.0
	portable-atomic-util@0.2.8
	proc-exit@2.0.2
	proc-macro2@1.0.107
	quote@1.0.47
	r-efi@6.0.0
	ref-cast@1.0.27
	ref-cast-impl@1.0.27
	regex@1.13.1
	regex-automata@0.4.18
	regex-syntax@0.8.11
	rust-stemmers@1.2.0
	rustc-demangle@0.1.28
	rustc_version@0.4.1
	rustix@1.1.6
	same-file@1.0.6
	schemars@1.2.3
	schemars_derive@1.2.3
	semver@1.0.28
	serde@1.0.229
	serde_core@1.0.229
	serde_derive@1.0.229
	serde_derive_internals@0.30.0
	serde_json@1.0.154
	serde_spanned@1.1.2
	shlex@2.0.1
	similar@3.2.1
	siphasher@1.0.4
	snapbox@1.2.2
	snapbox-macros@1.1.0
	strsim@0.11.1
	syn@2.0.119
	syn@3.0.9
	sysinfo@0.38.4
	tempfile@3.27.0
	termcolor@1.4.1
	thiserror@2.0.21
	thiserror-impl@2.0.21
	toml@1.2.0+spec-1.1.0
	toml_datetime@1.1.2+spec-1.1.0
	toml_parser@1.1.5+spec-1.1.0
	toml_writer@1.2.0+spec-1.1.0
	unicase@2.10.0
	unicode-ident@1.0.27
	unicode-segmentation@1.13.3
	unicode-xid@0.2.6
	utf8parse@0.2.2
	uuid@1.29.0
	vcpkg@0.2.15
	wait-timeout@0.2.1
	walkdir@2.5.0
	winapi@0.3.9
	winapi-i686-pc-windows-gnu@0.4.0
	winapi-util@0.1.11
	winapi-x86_64-pc-windows-gnu@0.4.0
	windows@0.62.2
	windows-collections@0.3.2
	windows-core@0.62.2
	windows-future@0.3.2
	windows-implement@0.60.2
	windows-interface@0.59.3
	windows-link@0.2.1
	windows-numerics@0.3.1
	windows-result@0.4.1
	windows-strings@0.5.1
	windows-sys@0.61.2
	windows-threading@0.2.1
	winnow@1.0.4
	zmij@1.0.23
"

inherit cargo

DESCRIPTION="Nitpicking your commit history"
HOMEPAGE="https://github.com/crate-ci/committed"
SRC_URI="
	https://github.com/crate-ci/committed/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
	${CARGO_CRATE_URIS}
"

LICENSE="|| ( Apache-2.0 MIT )"
# Dependent crate licenses
LICENSE+=" Apache-2.0 MIT Unicode-3.0 ZLIB"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	dev-libs/libgit2:=
"
RDEPEND="${DEPEND}"
BDEPEND="
	virtual/pkgconfig
"

QA_FLAGS_IGNORED="usr/bin/.*"

src_compile() {
	cargo_src_compile --package committed
}

src_install() {
	cargo_src_install --path crates/committed
	einstalldocs
}
