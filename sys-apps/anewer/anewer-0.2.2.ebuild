# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

CRATES="
	ahash@0.8.12
	anstream@0.6.18
	anstyle@1.0.10
	anstyle-parse@0.2.6
	anstyle-query@1.1.2
	anstyle-wincon@3.0.7
	anyhow@1.0.103
	cfg-if@1.0.0
	clap@4.5.27
	clap_builder@4.5.27
	clap_derive@4.5.24
	clap_lex@0.7.4
	colorchoice@1.0.3
	getrandom@0.3.4
	heck@0.5.0
	is_terminal_polyfill@1.70.1
	libc@0.2.169
	memchr@2.8.3
	once_cell@1.20.2
	proc-macro2@1.0.93
	quote@1.0.47
	r-efi@5.3.0
	strsim@0.11.1
	syn@2.0.96
	unicode-ident@1.0.14
	utf8parse@0.2.2
	version_check@0.9.5
	wasip2@1.0.4+wasi-0.2.12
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
	wit-bindgen@0.57.1
	zerocopy@0.8.56
	zerocopy-derive@0.8.56
"

inherit cargo

DESCRIPTION="Appends lines from stdin to a file if they don't already exist in the file"
HOMEPAGE="https://github.com/ysf/anewer"
SRC_URI="
	https://github.com/ysf/anewer/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
	${CARGO_CRATE_URIS}
"

LICENSE="GPL-3+"
# Dependent crate licenses
LICENSE+=" MIT Unicode-3.0"
SLOT="0"
KEYWORDS="amd64"

QA_FLAGS_IGNORED="usr/bin/.*"
