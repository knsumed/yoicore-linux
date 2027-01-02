# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

CRATES="
	anstream@0.6.21
	anstyle@1.0.13
	anstyle-parse@0.2.7
	anstyle-query@1.1.4
	anstyle-wincon@3.0.10
	assert_into@1.1.0
	bitflags@1.3.2
	bitflags@2.9.4
	cfg-if@1.0.3
	cfg_aliases@0.2.1
	clap@4.5.48
	clap_builder@4.5.48
	clap_derive@4.5.47
	clap_lex@0.7.5
	colorchoice@1.0.4
	core-foundation@0.10.1
	core-foundation-sys@0.8.7
	crossbeam-channel@0.5.15
	crossbeam-deque@0.8.6
	crossbeam-epoch@0.9.18
	crossbeam-utils@0.8.21
	ctrlc@3.5.0
	dispatch@0.2.0
	either@1.15.0
	heck@0.5.0
	io-kit-sys@0.4.1
	is_terminal_polyfill@1.70.1
	libc@0.2.176
	libudev@0.3.0
	libudev-sys@0.1.4
	mach2@0.4.3
	memchr@2.7.6
	nix@0.26.4
	nix@0.30.1
	ntapi@0.4.1
	once_cell_polyfill@1.70.1
	pbr@1.1.1
	pkg-config@0.3.32
	proc-macro2@1.0.101
	quote@1.0.41
	rayon@1.11.0
	rayon-core@1.13.0
	scopeguard@1.2.0
	serialport@4.7.3
	static_assertions@1.1.0
	strsim@0.11.1
	syn@2.0.106
	sysinfo@0.32.1
	thiserror@2.0.17
	thiserror-impl@2.0.17
	unescaper@0.1.6
	unicode-ident@1.0.19
	utf8parse@0.2.2
	winapi@0.3.9
	winapi-i686-pc-windows-gnu@0.4.0
	winapi-x86_64-pc-windows-gnu@0.4.0
	windows@0.57.0
	windows-core@0.57.0
	windows-implement@0.57.0
	windows-interface@0.57.0
	windows-link@0.2.0
	windows-result@0.1.2
	windows-sys@0.60.2
	windows-sys@0.61.1
	windows-targets@0.52.6
	windows-targets@0.53.4
	windows_aarch64_gnullvm@0.52.6
	windows_aarch64_gnullvm@0.53.0
	windows_aarch64_msvc@0.52.6
	windows_aarch64_msvc@0.53.0
	windows_i686_gnu@0.52.6
	windows_i686_gnu@0.53.0
	windows_i686_gnullvm@0.52.6
	windows_i686_gnullvm@0.53.0
	windows_i686_msvc@0.52.6
	windows_i686_msvc@0.53.0
	windows_x86_64_gnu@0.52.6
	windows_x86_64_gnu@0.53.0
	windows_x86_64_gnullvm@0.52.6
	windows_x86_64_gnullvm@0.53.0
	windows_x86_64_msvc@0.52.6
	windows_x86_64_msvc@0.53.0
	zerocopy@0.8.27
	zerocopy-derive@0.8.27
"

inherit cargo

DESCRIPTION="Convert ELF files to UF2 for USB Flashing Bootloaders"
HOMEPAGE="https://github.com/JoNil/elf2uf2-rs"
SRC_URI="
	https://github.com/JoNil/elf2uf2-rs/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz
	${CARGO_CRATE_URIS}
"

LICENSE="0BSD"
# Dependent crate licenses
LICENSE+=" MIT MPL-2.0 Unicode-3.0"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	virtual/libudev:=
"
RDEPEND="${DEPEND}"
BDEPEND="
	virtual/pkgconfig
"

QA_FLAGS_IGNORED="usr/bin/.*"
