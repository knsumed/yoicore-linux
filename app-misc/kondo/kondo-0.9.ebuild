# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

CRATES="
	aho-corasick@1.1.4
	anstream@0.6.21
	anstyle@1.0.13
	anstyle-parse@0.2.7
	anstyle-query@1.1.5
	anstyle-wincon@3.0.11
	bstr@1.12.1
	clap@4.5.54
	clap_builder@4.5.54
	clap_complete@4.5.65
	clap_derive@4.5.49
	clap_lex@0.7.7
	colorchoice@1.0.4
	console@0.15.11
	crossbeam-deque@0.8.6
	crossbeam-epoch@0.9.18
	crossbeam-utils@0.8.21
	encode_unicode@1.0.0
	globset@0.4.18
	heck@0.5.0
	ignore@0.4.25
	is_terminal_polyfill@1.70.2
	libc@0.2.180
	log@0.4.29
	memchr@2.7.6
	once_cell@1.21.3
	once_cell_polyfill@1.70.2
	proc-macro2@1.0.106
	quote@1.0.44
	regex-automata@0.4.13
	regex-syntax@0.8.8
	same-file@1.0.6
	serde@1.0.228
	serde_core@1.0.228
	serde_derive@1.0.228
	strsim@0.11.1
	syn@2.0.114
	unicode-ident@1.0.22
	unicode-width@0.2.2
	utf8parse@0.2.2
	walkdir@2.5.0
	winapi-util@0.1.11
	windows-link@0.2.1
	windows-sys@0.59.0
	windows-sys@0.61.2
	windows-targets@0.52.6
	windows_aarch64_gnullvm@0.52.6
	windows_aarch64_msvc@0.52.6
	windows_i686_gnu@0.52.6
	windows_i686_gnullvm@0.52.6
	windows_i686_msvc@0.52.6
	windows_x86_64_gnu@0.52.6
	windows_x86_64_gnullvm@0.52.6
	windows_x86_64_msvc@0.52.6
"

inherit cargo

DESCRIPTION="Clean build artifacts from software projects"
HOMEPAGE="https://github.com/tbillington/kondo"
SRC_URI="
	https://github.com/tbillington/kondo/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
	${CARGO_CRATE_URIS}
"

LICENSE="MIT"
# Dependent crate licenses
LICENSE+=" MIT"
SLOT="0"
KEYWORDS="amd64"

QA_FLAGS_IGNORED="usr/bin/.*"

src_compile() {
	cargo_src_compile --package kondo
}

src_install() {
	cargo_src_install --path kondo
	einstalldocs
}
