# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

CRATES="
	aho-corasick@1.1.5
	anstream@1.0.0
	anstyle@1.0.14
	anstyle-parse@1.0.0
	anstyle-query@1.1.5
	anstyle-wincon@3.0.11
	anyhow@1.0.104
	bitflags@1.3.2
	bitflags@2.13.2
	cc@1.4.5
	cfg-if@1.0.4
	clap@4.6.6
	clap-verbosity-flag@3.0.4
	clap_builder@4.6.6
	clap_derive@4.6.4
	clap_lex@1.1.0
	clap_mangen@0.3.3
	colorchoice@1.0.5
	crossbeam-deque@0.8.8
	crossbeam-epoch@0.9.21
	crossbeam-utils@0.8.23
	defmt@1.1.1
	defmt-macros@1.1.1
	defmt-parser@1.0.0
	either@1.18.0
	env_filter@2.0.0
	env_logger@0.11.11
	equivalent@1.0.2
	errno@0.3.14
	fastrand@2.5.0
	find-msvc-tools@0.1.12
	getrandom@0.4.3
	git2@0.21.0
	hashbrown@0.17.1
	heck@0.5.0
	home@0.5.12
	indexmap@2.14.2
	is_terminal_polyfill@1.70.2
	itoa@1.0.18
	jiff@0.2.35
	jiff-core@0.1.0
	jiff-static@0.2.35
	jobserver@0.1.35
	libc@0.2.189
	libgit2-sys@0.18.8+1.9.7
	libz-sys@1.1.29
	linux-raw-sys@0.12.1
	log@0.4.34
	memchr@2.8.3
	once_cell@1.21.4
	once_cell_polyfill@1.70.2
	pkg-config@0.3.34
	portable-atomic@1.15.0
	portable-atomic-util@0.2.8
	proc-macro2@1.0.107
	quote@1.0.47
	r-efi@6.0.0
	rayon@1.12.0
	rayon-core@1.13.0
	regex@1.13.1
	regex-automata@0.4.18
	regex-syntax@0.8.11
	roff@1.1.1
	rustix@1.1.4
	serde@1.0.229
	serde_core@1.0.229
	serde_derive@1.0.229
	serde_json@1.0.151
	serde_spanned@1.1.1
	shlex@2.0.1
	strsim@0.11.1
	syn@2.0.119
	syn@3.0.5
	tempfile@3.27.0
	termcolor@1.4.1
	thiserror@2.0.20
	thiserror-impl@2.0.20
	toml@1.1.6+spec-1.1.0
	toml_datetime@1.1.1+spec-1.1.0
	toml_parser@1.1.3+spec-1.1.0
	toml_writer@1.1.2+spec-1.1.0
	unicode-ident@1.0.24
	user_dirs@0.2.0
	utf8parse@0.2.2
	vcpkg@0.2.15
	winapi-util@0.1.11
	windows-link@0.2.1
	windows-sys@0.61.2
	winnow@1.0.4
	zmij@1.0.23
"

inherit cargo

DESCRIPTION="A CLI tool to help keep track of Git repositories"
HOMEPAGE="https://github.com/nickgerace/gfold"
SRC_URI="
	https://github.com/nickgerace/gfold/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz
	${CARGO_CRATE_URIS}
"

LICENSE="Apache-2.0"
# Dependent crate licenses
LICENSE+=" MIT Unicode-3.0"
SLOT="0"
KEYWORDS="amd64"

QA_FLAGS_IGNORED="usr/bin/.*"

src_prepare() {
	default
	# asks for the mold linker
	rm .cargo/config.toml || die
}
