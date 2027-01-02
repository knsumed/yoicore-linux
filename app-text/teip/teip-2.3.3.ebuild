# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

CRATES="
	aho-corasick@1.1.2
	anes@0.1.6
	ansi_term@0.12.1
	anstyle@1.0.4
	assert_cmd@1.0.8
	atty@0.2.14
	autocfg@1.1.0
	bindgen@0.64.0
	bitflags@1.3.2
	bitflags@2.4.2
	bstr@0.2.17
	bumpalo@3.14.0
	cast@0.3.0
	cc@1.0.83
	cexpr@0.6.0
	cfg-if@0.1.10
	cfg-if@1.0.0
	ciborium@0.2.1
	ciborium-io@0.2.1
	ciborium-ll@0.2.1
	clang-sys@1.7.0
	clap@2.34.0
	clap@4.4.18
	clap_builder@4.4.18
	clap_lex@0.6.0
	criterion@0.5.1
	criterion-plot@0.5.0
	crossbeam-deque@0.8.5
	crossbeam-epoch@0.9.18
	crossbeam-utils@0.8.19
	difflib@0.4.0
	doc-comment@0.3.3
	either@1.9.0
	env_logger@0.10.2
	errno@0.3.8
	glob@0.3.1
	half@1.8.2
	heck@0.3.3
	hermit-abi@0.1.19
	hermit-abi@0.3.4
	home@0.5.9
	humantime@2.1.0
	is-terminal@0.4.10
	itertools@0.10.5
	itoa@1.0.10
	js-sys@0.3.67
	lazy_static@1.4.0
	lazycell@1.3.0
	libc@0.2.152
	libloading@0.8.1
	linux-raw-sys@0.4.13
	log@0.4.20
	memchr@2.7.1
	minimal-lexical@0.2.1
	nom@7.1.3
	num-traits@0.2.17
	once_cell@1.19.0
	oorandom@11.1.3
	peeking_take_while@0.1.2
	pkg-config@0.3.29
	plotters@0.3.5
	plotters-backend@0.3.5
	plotters-svg@0.3.5
	predicates@2.1.5
	predicates-core@1.0.6
	predicates-tree@1.0.9
	proc-macro-error@1.0.4
	proc-macro-error-attr@1.0.4
	proc-macro2@1.0.78
	quote@1.0.35
	rayon@1.8.1
	rayon-core@1.12.1
	regex@1.10.3
	regex-automata@0.1.10
	regex-automata@0.4.4
	regex-syntax@0.8.2
	rustc-hash@1.1.0
	rustix@0.38.30
	ryu@1.0.16
	same-file@1.0.6
	serde@1.0.195
	serde_derive@1.0.195
	serde_json@1.0.111
	shlex@1.3.0
	strsim@0.8.0
	structopt@0.3.26
	structopt-derive@0.4.18
	syn@1.0.109
	syn@2.0.48
	termcolor@1.4.1
	termtree@0.4.1
	textwrap@0.11.0
	tinytemplate@1.2.1
	unicode-ident@1.0.12
	unicode-segmentation@1.10.1
	unicode-width@0.1.11
	vec_map@0.8.2
	version_check@0.9.4
	wait-timeout@0.2.0
	walkdir@2.4.0
	wasm-bindgen@0.2.90
	wasm-bindgen-backend@0.2.90
	wasm-bindgen-macro@0.2.90
	wasm-bindgen-macro-support@0.2.90
	wasm-bindgen-shared@0.2.90
	web-sys@0.3.67
	which@4.4.2
	winapi@0.3.9
	winapi-i686-pc-windows-gnu@0.4.0
	winapi-util@0.1.6
	winapi-x86_64-pc-windows-gnu@0.4.0
	windows-sys@0.48.0
	windows-sys@0.52.0
	windows-targets@0.48.5
	windows-targets@0.52.0
	windows_aarch64_gnullvm@0.48.5
	windows_aarch64_gnullvm@0.52.0
	windows_aarch64_msvc@0.48.5
	windows_aarch64_msvc@0.52.0
	windows_i686_gnu@0.48.5
	windows_i686_gnu@0.52.0
	windows_i686_msvc@0.48.5
	windows_i686_msvc@0.52.0
	windows_x86_64_gnu@0.48.5
	windows_x86_64_gnu@0.52.0
	windows_x86_64_gnullvm@0.48.5
	windows_x86_64_gnullvm@0.52.0
	windows_x86_64_msvc@0.48.5
	windows_x86_64_msvc@0.52.0
"

declare -A GIT_CRATES=(
	[onig]="https://github.com/rust-onig/rust-onig;fa90c0e97e90a056af89f183b23cd417b59ee6a2;rust-onig-%commit%/onig"
	[onig_sys]="https://github.com/rust-onig/rust-onig;fa90c0e97e90a056af89f183b23cd417b59ee6a2;rust-onig-%commit%/onig_sys"
)

inherit cargo

DESCRIPTION="Let a command change only the selected part of its input"
HOMEPAGE="https://github.com/greymd/teip"
SRC_URI="
	https://github.com/greymd/teip/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
	${CARGO_CRATE_URIS}
"

LICENSE="MIT"
# Dependent crate licenses
LICENSE+=" Apache-2.0 BSD ISC Unicode-DFS-2016"
SLOT="0"
KEYWORDS="amd64"

QA_FLAGS_IGNORED="usr/bin/.*"

src_prepare() {
	default
	# cargo.eclass points onig to the unpacked checkout, which brings its own onig_sys
	sed -i -e '/^\[patch.crates-io\]/d' -e '/^onig_sys = /d' Cargo.toml || die
}

src_install() {
	cargo_src_install
	doman man/teip.1
	einstalldocs
}
