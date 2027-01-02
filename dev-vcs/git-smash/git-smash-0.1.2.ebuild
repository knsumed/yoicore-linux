# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

CRATES="
	ahash@0.8.12
	aho-corasick@1.1.4
	anstream@0.6.21
	anstyle@1.0.13
	anstyle-parse@0.2.7
	anstyle-query@1.1.5
	anstyle-wincon@3.0.11
	anyhow@1.0.101
	cfg-if@1.0.4
	clap@4.5.57
	clap_builder@4.5.57
	clap_complete@4.5.65
	clap_derive@4.5.55
	clap_lex@0.7.7
	colorchoice@1.0.4
	getrandom@0.3.4
	heck@0.5.0
	is_terminal_polyfill@1.70.2
	libc@0.2.180
	memchr@2.8.0
	once_cell@1.21.3
	once_cell_polyfill@1.70.2
	proc-macro2@1.0.106
	quote@1.0.44
	r-efi@5.3.0
	regex@1.12.3
	regex-automata@0.4.14
	regex-syntax@0.8.9
	semver@1.0.27
	strsim@0.11.1
	strum@0.27.2
	strum_macros@0.27.2
	syn@2.0.114
	unicode-ident@1.0.22
	utf8parse@0.2.2
	version_check@0.9.5
	wasip2@1.0.2+wasi-0.2.9
	windows-link@0.2.1
	windows-sys@0.61.2
	wit-bindgen@0.51.0
	zerocopy@0.8.39
	zerocopy-derive@0.8.39
"

inherit cargo

DESCRIPTION="Smash staged changes into previous commits to support your Git workflow"
HOMEPAGE="https://github.com/anthraxx/git-smash"
SRC_URI="
	https://github.com/anthraxx/git-smash/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
	${CARGO_CRATE_URIS}
"

LICENSE="MIT"
# Dependent crate licenses
LICENSE+=" Unicode-3.0"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	app-shells/fzf
	dev-vcs/git
"

QA_FLAGS_IGNORED="usr/bin/.*"
