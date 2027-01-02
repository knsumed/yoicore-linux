# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

CRATES="
	aho-corasick@1.1.3
	anstream@0.6.18
	anstyle@1.0.10
	anstyle-parse@0.2.6
	anstyle-query@1.1.2
	anstyle-wincon@3.0.7
	assert_cmd@2.0.17
	assert_fs@1.1.3
	autocfg@1.4.0
	bitflags@2.9.0
	bstr@1.11.3
	cfg-if@1.0.0
	clap@4.5.39
	clap-cargo@0.15.2
	clap_builder@4.5.39
	clap_derive@4.5.32
	clap_lex@0.7.4
	colorchoice@1.0.3
	crossbeam-deque@0.8.6
	crossbeam-epoch@0.9.18
	crossbeam-utils@0.8.21
	difflib@0.4.0
	doc-comment@0.3.3
	either@1.15.0
	errno@0.3.10
	fastrand@2.3.0
	float-cmp@0.10.0
	getrandom@0.3.2
	globset@0.4.16
	globwalk@0.9.1
	heck@0.5.0
	ignore@0.4.23
	is_terminal_polyfill@1.70.1
	itertools@0.14.0
	json@0.12.4
	libc@0.2.171
	linux-raw-sys@0.9.3
	log@0.4.26
	memchr@2.7.4
	normalize-line-endings@0.3.0
	num-traits@0.2.19
	once_cell@1.21.1
	predicates@3.1.3
	predicates-core@1.0.9
	predicates-tree@1.0.12
	proc-macro2@1.0.94
	quote@1.0.40
	r-efi@5.2.0
	rayon@1.10.0
	rayon-core@1.12.1
	regex@1.11.1
	regex-automata@0.4.9
	regex-syntax@0.8.5
	rustix@1.0.3
	same-file@1.0.6
	serde@1.0.219
	serde_derive@1.0.219
	strsim@0.11.1
	syn@2.0.100
	tempfile@3.19.0
	termcolor@1.4.1
	termtree@0.5.1
	unicode-ident@1.0.18
	utf8parse@0.2.2
	wait-timeout@0.2.1
	walkdir@2.5.0
	wasi@0.14.2+wasi-0.2.4
	winapi-util@0.1.9
	windows-sys@0.59.0
	windows-targets@0.52.6
	windows_aarch64_gnullvm@0.52.6
	windows_aarch64_msvc@0.52.6
	windows_i686_gnu@0.52.6
	windows_i686_gnullvm@0.52.6
	windows_i686_msvc@0.52.6
	windows_x86_64_gnu@0.52.6
	windows_x86_64_gnullvm@0.52.6
	windows_x86_64_msvc@0.52.6
	wit-bindgen-rt@0.39.0
"

inherit cargo

DESCRIPTION="A Cargo subcommand to build and test all feature flag combinations"
HOMEPAGE="https://github.com/frewsxcv/cargo-all-features"
SRC_URI="
	https://github.com/frewsxcv/cargo-all-features/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz
	${CARGO_CRATE_URIS}
"

LICENSE="|| ( Apache-2.0 MIT )"
# Dependent crate licenses
LICENSE+=" Apache-2.0 MIT Unicode-3.0"
SLOT="0"
KEYWORDS="amd64"

QA_FLAGS_IGNORED="usr/bin/.*"
