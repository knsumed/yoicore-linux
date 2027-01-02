# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

RUST_MIN_VER="1.85.0"

CRATES="
	aho-corasick@1.1.5
	anstream@1.0.0
	anstyle@1.0.14
	anstyle-parse@1.0.0
	anstyle-query@1.1.5
	anstyle-wincon@3.0.11
	ar@0.9.0
	bitflags@2.13.1
	bumpalo@3.20.3
	cargo_toml@1.0.1
	cc@1.4.4
	cfg-if@1.0.4
	clap@4.6.6
	clap_builder@4.6.6
	clap_lex@1.1.0
	colorchoice@1.0.5
	crc32fast@1.5.1
	crossbeam-deque@0.8.7
	crossbeam-epoch@0.9.20
	crossbeam-utils@0.8.22
	downcast@0.11.0
	either@1.18.0
	elf@0.8.0
	env_filter@2.0.0
	env_logger@0.11.11
	equivalent@1.0.2
	errno@0.3.14
	fastrand@2.5.0
	filetime@0.2.29
	find-msvc-tools@0.1.11
	flate2@1.1.10
	fragile@2.1.0
	futures-core@0.3.34
	getrandom@0.4.3
	glob@0.3.4
	hashbrown@0.17.1
	indexmap@2.14.1
	is_terminal_polyfill@1.70.2
	itertools@0.15.0
	itoa@1.0.18
	libc@0.2.189
	linux-raw-sys@0.12.1
	log@0.4.34
	lzma-sys@0.1.20
	memchr@2.8.3
	mockall@0.15.0
	mockall_derive@0.15.0
	once_cell@1.21.4
	once_cell_polyfill@1.70.2
	pkg-config@0.3.34
	predicates@3.1.4
	predicates-core@1.0.10
	predicates-tree@1.0.13
	proc-macro2@1.0.107
	quick-error@2.0.1
	quote@1.0.47
	r-efi@6.0.0
	rayon@1.12.0
	rayon-core@1.13.0
	regex@1.13.1
	regex-automata@0.4.18
	regex-syntax@0.8.11
	relative-path@1.9.3
	rstest@0.26.1
	rstest_macros@0.26.1
	rustc_version@0.4.1
	rustix@1.1.4
	semver@1.0.28
	serde@1.0.229
	serde_core@1.0.229
	serde_derive@1.0.229
	serde_json@1.0.151
	serde_spanned@1.1.1
	shlex@2.0.1
	simd-adler32@0.3.10
	strsim@0.11.1
	syn@2.0.119
	syn@3.0.4
	tar@0.4.46
	tempfile@3.27.0
	termtree@0.5.1
	toml@1.1.4+spec-1.1.0
	toml_datetime@1.1.1+spec-1.1.0
	toml_parser@1.1.3+spec-1.1.0
	toml_writer@1.1.2+spec-1.1.0
	unicode-ident@1.0.24
	utf8parse@0.2.2
	windows-link@0.2.1
	windows-sys@0.61.2
	winnow@1.0.4
	xz2@0.1.7
	zlib-rs@0.6.7
	zmij@1.0.23
	zopfli@0.8.3
"

inherit cargo

DESCRIPTION="Cargo subcommand that generates Debian packages"
HOMEPAGE="https://github.com/kornelski/cargo-deb"
SRC_URI="
	https://github.com/kornelski/cargo-deb/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
	${CARGO_CRATE_URIS}
"

LICENSE="MIT"
# Dependent crate licenses
LICENSE+=" Apache-2.0 Unicode-3.0 ZLIB"
SLOT="0"
KEYWORDS="amd64"

QA_FLAGS_IGNORED="usr/bin/.*"
