# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

RUST_MIN_VER="1.74.0"

CRATES="
	ahash@0.8.11
	allocator-api2@0.2.18
	autocfg@1.3.0
	bitflags@2.6.0
	cassowary@0.3.0
	castaway@0.2.3
	cfg-if@1.0.0
	compact_str@0.7.1
	crossterm@0.27.0
	crossterm_winapi@0.9.1
	dirs@5.0.1
	dirs-sys@0.4.1
	either@1.13.0
	equivalent@1.0.1
	getrandom@0.2.15
	hashbrown@0.14.5
	heck@0.5.0
	indexmap@2.5.0
	itertools@0.13.0
	itoa@1.0.11
	libc@0.2.155
	libredox@0.1.3
	lock_api@0.4.12
	log@0.4.22
	lru@0.12.4
	memchr@2.7.4
	mio@0.8.11
	once_cell@1.19.0
	option-ext@0.2.0
	parking_lot@0.12.3
	parking_lot_core@0.9.10
	paste@1.0.15
	proc-macro2@1.0.86
	quote@1.0.36
	ratatui@0.27.0
	redox_syscall@0.5.3
	redox_users@0.4.5
	rustversion@1.0.17
	ryu@1.0.18
	scopeguard@1.2.0
	serde@1.0.204
	serde_derive@1.0.204
	serde_json@1.0.122
	serde_spanned@0.6.8
	signal-hook@0.3.17
	signal-hook-mio@0.2.4
	signal-hook-registry@1.4.2
	smallvec@1.13.2
	stability@0.2.1
	static_assertions@1.1.0
	strum@0.26.3
	strum_macros@0.26.4
	syn@2.0.72
	thiserror@1.0.63
	thiserror-impl@1.0.63
	toml@0.8.19
	toml_datetime@0.6.8
	toml_edit@0.22.22
	tui-input@0.9.0
	unicode-ident@1.0.12
	unicode-segmentation@1.11.0
	unicode-truncate@1.1.0
	unicode-width@0.1.13
	version_check@0.9.5
	wasi@0.11.0+wasi-snapshot-preview1
	winapi@0.3.9
	winapi-i686-pc-windows-gnu@0.4.0
	winapi-x86_64-pc-windows-gnu@0.4.0
	windows-sys@0.48.0
	windows-targets@0.48.5
	windows-targets@0.52.6
	windows_aarch64_gnullvm@0.48.5
	windows_aarch64_gnullvm@0.52.6
	windows_aarch64_msvc@0.48.5
	windows_aarch64_msvc@0.52.6
	windows_i686_gnu@0.48.5
	windows_i686_gnu@0.52.6
	windows_i686_gnullvm@0.52.6
	windows_i686_msvc@0.48.5
	windows_i686_msvc@0.52.6
	windows_x86_64_gnu@0.48.5
	windows_x86_64_gnu@0.52.6
	windows_x86_64_gnullvm@0.48.5
	windows_x86_64_gnullvm@0.52.6
	windows_x86_64_msvc@0.48.5
	windows_x86_64_msvc@0.52.6
	winnow@0.6.20
	zerocopy@0.7.35
	zerocopy-derive@0.7.35
"

inherit cargo

DESCRIPTION="Terminal kanban board for tasks"
HOMEPAGE="https://github.com/GabAlpha/basilk"
SRC_URI="
	https://github.com/GabAlpha/basilk/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz
	${CARGO_CRATE_URIS}
"

LICENSE="|| ( Apache-2.0 MIT )"
# Dependent crate licenses
LICENSE+=" MPL-2.0 Unicode-DFS-2016"
SLOT="0"
KEYWORDS="amd64"

QA_FLAGS_IGNORED="usr/bin/.*"
