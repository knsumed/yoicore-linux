# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

RUST_MIN_VER="1.72.0"

CRATES="
	ahash@0.8.8
	allocator-api2@0.2.16
	ansi_term@0.12.1
	anyhow@1.0.79
	atty@0.2.14
	autocfg@1.1.0
	bit-set@0.5.3
	bit-vec@0.6.3
	bitflags@1.3.2
	bitflags@2.4.2
	cassowary@0.3.0
	castaway@0.2.2
	cfg-if@1.0.0
	clap@2.34.0
	compact_str@0.7.1
	ctrlc@3.4.2
	either@1.10.0
	getrandom@0.2.12
	hashbrown@0.14.3
	heck@0.3.3
	heck@0.4.1
	hermit-abi@0.1.19
	indoc@2.0.4
	itertools@0.12.1
	itoa@1.0.10
	lazy_static@1.4.0
	libc@0.2.153
	libredox@0.0.2
	lru@0.12.2
	nix@0.27.1
	num-traits@0.2.18
	numtoa@0.1.0
	once_cell@1.19.0
	paste@1.0.14
	ppv-lite86@0.2.17
	proc-macro-error@1.0.4
	proc-macro-error-attr@1.0.4
	proc-macro2@1.0.78
	quote@1.0.35
	rand@0.8.5
	rand_chacha@0.3.1
	rand_core@0.6.4
	ratatui@0.26.0
	redox_syscall@0.4.1
	redox_termios@0.1.3
	rustversion@1.0.14
	ryu@1.0.16
	stability@0.1.1
	static_assertions@1.1.0
	strsim@0.8.0
	structopt@0.3.26
	structopt-derive@0.4.18
	strum@0.26.1
	strum_macros@0.26.1
	syn@1.0.109
	syn@2.0.48
	termion@3.0.0
	textwrap@0.11.0
	thiserror@1.0.57
	thiserror-impl@1.0.57
	typed-builder@0.18.1
	typed-builder-macro@0.18.1
	unicode-ident@1.0.12
	unicode-segmentation@1.11.0
	unicode-width@0.1.11
	vec_map@0.8.2
	version_check@0.9.4
	wasi@0.11.0+wasi-snapshot-preview1
	winapi@0.3.9
	winapi-i686-pc-windows-gnu@0.4.0
	winapi-x86_64-pc-windows-gnu@0.4.0
	windows-sys@0.52.0
	windows-targets@0.52.0
	windows_aarch64_gnullvm@0.52.0
	windows_aarch64_msvc@0.52.0
	windows_i686_gnu@0.52.0
	windows_i686_msvc@0.52.0
	windows_x86_64_gnu@0.52.0
	windows_x86_64_gnullvm@0.52.0
	windows_x86_64_msvc@0.52.0
	zerocopy@0.7.32
	zerocopy-derive@0.7.32
"

inherit cargo

DESCRIPTION="Minesweeper for the terminal with mouse support"
HOMEPAGE="https://github.com/cpcloud/minesweep-rs"
SRC_URI="
	https://github.com/cpcloud/minesweep-rs/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
	${CARGO_CRATE_URIS}
"

LICENSE="Apache-2.0"
# Dependent crate licenses
LICENSE+=" MIT Unicode-DFS-2016"
SLOT="0"
KEYWORDS="amd64"

QA_FLAGS_IGNORED="usr/bin/.*"
