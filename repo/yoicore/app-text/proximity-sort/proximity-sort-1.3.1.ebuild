# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8


CRATES="
	anstream@1.0.0
	anstyle@1.0.14
	anstyle-parse@1.0.0
	anstyle-query@1.1.5
	anstyle-wincon@3.0.11
	bitflags@2.13.2
	clap@4.6.9
	clap_builder@4.6.7
	clap_derive@4.6.9
	clap_lex@1.1.2
	colorchoice@1.0.5
	errno@0.3.15
	heck@0.5.0
	is_terminal_polyfill@1.70.2
	libc@0.2.191
	linux-raw-sys@0.12.1
	once_cell_polyfill@1.70.2
	proc-macro2@1.0.107
	quote@1.0.47
	rustix@1.1.6
	strsim@0.11.1
	syn@3.0.10
	terminal_size@0.4.4
	unicode-ident@1.0.27
	utf8parse@0.2.2
	windows-link@0.2.1
	windows-sys@0.61.2
"

inherit cargo

DESCRIPTION="Simple command-line utility for sorting inputs by proximity to a path argument"
HOMEPAGE="https://github.com/jonhoo/proximity-sort"
SRC_URI="
	https://github.com/jonhoo/proximity-sort/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
	${CARGO_CRATE_URIS}
"

LICENSE="MIT"
# Dependent crate licenses
LICENSE+=" Unicode-3.0"
SLOT="0"
KEYWORDS="amd64"

QA_FLAGS_IGNORED="usr/bin/.*"
