# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

CRATES="
	aho-corasick@1.1.4
	anyhow@1.0.103
	atty@0.2.14
	bitflags@1.3.2
	cfg-if@1.0.4
	embuild@0.33.2
	env_logger@0.9.3
	filetime@0.2.29
	hermit-abi@0.1.19
	humantime@2.4.0
	libc@0.2.186
	log@0.4.33
	memchr@2.8.3
	proc-macro2@1.0.106
	quote@1.0.46
	regex@1.13.1
	regex-automata@0.4.16
	regex-syntax@0.8.11
	shlex@1.3.0
	syn@2.0.119
	termcolor@1.4.1
	thiserror@1.0.69
	thiserror-impl@1.0.69
	unicode-ident@1.0.24
	winapi@0.3.9
	winapi-i686-pc-windows-gnu@0.4.0
	winapi-util@0.1.11
	winapi-x86_64-pc-windows-gnu@0.4.0
	windows-link@0.2.1
	windows-sys@0.61.2
"

inherit cargo

DESCRIPTION="A linker proxy tool"
HOMEPAGE="https://github.com/esp-rs/embuild"
SRC_URI="
	https://static.crates.io/crates/${PN}/${P}.crate
	${CARGO_CRATE_URIS}
"

LICENSE="|| ( Apache-2.0 MIT )"
# Dependent crate licenses
LICENSE+=" MIT Unicode-3.0"
SLOT="0"
KEYWORDS="amd64"

QA_FLAGS_IGNORED="usr/bin/.*"
