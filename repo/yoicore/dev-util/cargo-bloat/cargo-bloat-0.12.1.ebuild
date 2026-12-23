# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

CRATES="
	aho-corasick@1.1.3
	binfarce@0.2.1
	fallible-iterator@0.2.0
	json@0.12.4
	libc@0.2.154
	memchr@2.7.2
	memmap2@0.9.4
	multimap@0.10.0
	pdb@0.8.0
	pico-args@0.5.0
	regex@1.10.4
	regex-automata@0.4.6
	regex-syntax@0.8.3
	scroll@0.11.0
	term_size@0.3.2
	uuid@1.8.0
	winapi@0.3.9
	winapi-i686-pc-windows-gnu@0.4.0
	winapi-x86_64-pc-windows-gnu@0.4.0
"

inherit cargo

DESCRIPTION="Find out what takes room in an executable"
HOMEPAGE="https://github.com/RazrFalcon/cargo-bloat"
SRC_URI="
	https://github.com/RazrFalcon/cargo-bloat/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
	${CARGO_CRATE_URIS}
"

LICENSE="MIT"
# Dependent crate licenses
LICENSE+=" MIT"
SLOT="0"
KEYWORDS="amd64"

QA_FLAGS_IGNORED="usr/bin/.*"
