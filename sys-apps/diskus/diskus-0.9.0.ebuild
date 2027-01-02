# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

RUST_MIN_VER="1.80.0"

CRATES="
	anstream@0.6.21
	anstyle@1.0.13
	anstyle-parse@0.2.7
	anstyle-query@1.1.5
	anstyle-wincon@3.0.11
	arrayvec@0.7.6
	atty@0.2.14
	bitflags@2.10.0
	clap@4.5.53
	clap_builder@4.5.53
	clap_lex@0.7.6
	colorchoice@1.0.4
	crossbeam-channel@0.5.15
	crossbeam-deque@0.8.6
	crossbeam-epoch@0.9.18
	crossbeam-utils@0.8.21
	either@1.15.0
	errno@0.3.14
	fuchsia-cprng@0.1.1
	hermit-abi@0.1.19
	humansize@2.1.3
	is_terminal_polyfill@1.70.2
	itoa@1.0.15
	libc@0.2.178
	libm@0.2.15
	linux-raw-sys@0.11.0
	num-format@0.4.4
	once_cell_polyfill@1.70.2
	rand@0.4.6
	rand_core@0.3.1
	rand_core@0.4.2
	rayon@1.11.0
	rayon-core@1.13.0
	rdrand@0.4.0
	remove_dir_all@0.5.3
	rustix@1.1.2
	strsim@0.11.1
	tempdir@0.3.7
	terminal_size@0.4.3
	utf8parse@0.2.2
	winapi@0.3.9
	winapi-i686-pc-windows-gnu@0.4.0
	winapi-x86_64-pc-windows-gnu@0.4.0
	windows-link@0.2.1
	windows-sys@0.60.2
	windows-sys@0.61.2
	windows-targets@0.53.5
	windows_aarch64_gnullvm@0.53.1
	windows_aarch64_msvc@0.53.1
	windows_i686_gnu@0.53.1
	windows_i686_gnullvm@0.53.1
	windows_i686_msvc@0.53.1
	windows_x86_64_gnu@0.53.1
	windows_x86_64_gnullvm@0.53.1
	windows_x86_64_msvc@0.53.1
"

inherit cargo

DESCRIPTION="Minimal and fast alternative to du -sh"
HOMEPAGE="https://github.com/sharkdp/diskus"
SRC_URI="
	https://github.com/sharkdp/diskus/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
	${CARGO_CRATE_URIS}
"

LICENSE="|| ( Apache-2.0 MIT )"
# Dependent crate licenses
LICENSE+=" ISC MIT"
SLOT="0"
KEYWORDS="amd64"

QA_FLAGS_IGNORED="usr/bin/.*"
