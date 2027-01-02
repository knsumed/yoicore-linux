# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

CRATES="
	adler32@1.2.0
	anyhow@1.0.79
	approx@0.5.1
	atty@0.2.14
	autocfg@1.0.1
	bisection@0.1.0
	bitflags@1.3.2
	cfg-if@1.0.0
	clap@3.0.5
	clap_derive@3.0.5
	crc32fast@1.3.2
	getrandom@0.2.3
	hashbrown@0.11.2
	heck@0.4.0
	hermit-abi@0.1.19
	include-flate@0.1.4
	include-flate-codegen@0.1.4
	include-flate-codegen-exports@0.1.4
	indexmap@1.8.0
	lazy_static@1.4.0
	libc@0.2.112
	libflate@1.2.0
	libflate_lz77@1.1.0
	memchr@2.4.1
	num-traits@0.2.17
	numtoa@0.1.0
	os_str_bytes@6.0.0
	ppv-lite86@0.2.16
	proc-macro-error@1.0.4
	proc-macro-error-attr@1.0.4
	proc-macro-hack@0.5.19
	proc-macro2@1.0.36
	quote@1.0.14
	rand@0.8.4
	rand_chacha@0.3.1
	rand_core@0.6.3
	rand_hc@0.3.1
	redox_syscall@0.2.10
	redox_termios@0.1.2
	rle-decode-fast@1.0.3
	strsim@0.10.0
	syn@1.0.85
	termcolor@1.1.2
	termion@1.5.6
	textwrap@0.14.2
	unicode-xid@0.2.2
	version_check@0.9.4
	wasi@0.10.2+wasi-snapshot-preview1
	winapi@0.3.9
	winapi-i686-pc-windows-gnu@0.4.0
	winapi-util@0.1.5
	winapi-x86_64-pc-windows-gnu@0.4.0
"

inherit cargo

DESCRIPTION="Typing test for the terminal"
HOMEPAGE="https://github.com/Samyak2/toipe"
SRC_URI="
	https://github.com/Samyak2/toipe/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
	${CARGO_CRATE_URIS}
"

LICENSE="MIT"
# Dependent crate licenses
LICENSE+=" Apache-2.0 ZLIB"
SLOT="0"
KEYWORDS="amd64"

QA_FLAGS_IGNORED="usr/bin/.*"
