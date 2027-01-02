# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

CRATES="
	ahash@0.8.7
	allocator-api2@0.2.16
	anstream@0.6.5
	anstyle@1.0.4
	anstyle-parse@0.2.3
	anstyle-query@1.0.2
	anstyle-wincon@3.0.2
	autocfg@1.1.0
	bitflags@1.3.2
	bitflags@2.4.1
	cassowary@0.3.0
	cfg-if@1.0.0
	clap@4.4.13
	clap_builder@4.4.12
	clap_derive@4.4.7
	clap_lex@0.6.0
	colorchoice@1.0.0
	core-foundation@0.9.4
	core-foundation-sys@0.8.6
	crossterm@0.27.0
	crossterm_winapi@0.9.1
	deranged@0.3.11
	device_query_revamped@2.2.1
	either@1.9.0
	hashbrown@0.14.3
	heck@0.4.1
	indoc@2.0.4
	itertools@0.12.0
	lazy_static@1.4.0
	libc@0.2.151
	lock_api@0.4.11
	log@0.4.20
	lru@0.12.1
	macos-accessibility-client@0.0.1
	mio@0.8.10
	num_threads@0.1.6
	once_cell@1.19.0
	parking_lot@0.12.1
	parking_lot_core@0.9.9
	paste@1.0.14
	pkg-config@0.3.28
	powerfmt@0.2.0
	proc-macro2@1.0.76
	quote@1.0.35
	ratatui@0.25.0
	readkey@0.2.1
	readmouse@0.2.1
	redox_syscall@0.1.57
	redox_syscall@0.4.1
	rustversion@1.0.14
	scopeguard@1.2.0
	serde@1.0.195
	serde_derive@1.0.195
	signal-hook@0.3.17
	signal-hook-mio@0.2.3
	signal-hook-registry@1.4.1
	simple-logging@2.0.2
	smallvec@1.11.2
	stability@0.1.1
	strsim@0.10.0
	strum@0.25.0
	strum_macros@0.25.3
	syn@1.0.109
	syn@2.0.48
	thread-id@3.3.0
	time@0.3.31
	time-core@0.1.2
	unicode-ident@1.0.12
	unicode-segmentation@1.10.1
	unicode-width@0.1.11
	utf8parse@0.2.1
	version_check@0.9.4
	wasi@0.11.0+wasi-snapshot-preview1
	winapi@0.3.9
	winapi-i686-pc-windows-gnu@0.4.0
	winapi-x86_64-pc-windows-gnu@0.4.0
	windows@0.48.0
	windows-sys@0.48.0
	windows-sys@0.52.0
	windows-targets@0.48.5
	windows-targets@0.52.0
	windows_aarch64_gnullvm@0.48.5
	windows_aarch64_gnullvm@0.52.0
	windows_aarch64_msvc@0.48.5
	windows_aarch64_msvc@0.52.0
	windows_i686_gnu@0.48.5
	windows_i686_gnu@0.52.0
	windows_i686_msvc@0.48.5
	windows_i686_msvc@0.52.0
	windows_x86_64_gnu@0.48.5
	windows_x86_64_gnu@0.52.0
	windows_x86_64_gnullvm@0.48.5
	windows_x86_64_gnullvm@0.52.0
	windows_x86_64_msvc@0.48.5
	windows_x86_64_msvc@0.52.0
	x11@2.21.0
	zerocopy@0.7.32
	zerocopy-derive@0.7.32
"

inherit cargo

DESCRIPTION="Keyboard tester in terminal"
HOMEPAGE="https://github.com/bloznelis/kbt"
SRC_URI="
	https://github.com/bloznelis/kbt/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz
	${CARGO_CRATE_URIS}
"

LICENSE="MIT"
# Dependent crate licenses
LICENSE+=" BSD Unicode-DFS-2016"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	x11-libs/libX11
"
RDEPEND="${DEPEND}"
BDEPEND="
	virtual/pkgconfig
"

QA_FLAGS_IGNORED="usr/bin/.*"
