# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

RUST_MIN_VER="1.85.0"

CRATES="
	android_system_properties@0.1.5
	anstream@1.0.0
	anstyle@1.0.13
	anstyle-parse@1.0.0
	anstyle-query@1.1.4
	anstyle-wincon@3.0.10
	autocfg@1.5.0
	bitflags@2.10.0
	bumpalo@3.19.0
	cc@1.2.45
	cfg-if@1.0.4
	chrono@0.4.44
	clap@4.6.1
	clap_builder@4.6.0
	clap_complete@4.6.5
	clap_derive@4.6.1
	clap_lex@1.0.0
	colorchoice@1.0.4
	convert_case@0.7.1
	core-foundation-sys@0.8.7
	crossterm@0.29.0
	crossterm_winapi@0.9.1
	derive_more@2.0.1
	derive_more-impl@2.0.1
	dirs@6.0.0
	dirs-sys@0.5.0
	document-features@0.2.12
	equivalent@1.0.2
	errno@0.3.14
	find-msvc-tools@0.1.4
	getrandom@0.2.16
	hashbrown@0.16.0
	heck@0.5.0
	iana-time-zone@0.1.64
	iana-time-zone-haiku@0.1.2
	indexmap@2.12.0
	is_terminal_polyfill@1.70.2
	js-sys@0.3.82
	libc@0.2.177
	libredox@0.1.10
	linux-raw-sys@0.11.0
	litrs@1.0.0
	lock_api@0.4.14
	log@0.4.28
	mio@1.1.0
	num-traits@0.2.19
	once_cell@1.21.3
	once_cell_polyfill@1.70.2
	option-ext@0.2.0
	parking_lot@0.12.5
	parking_lot_core@0.9.12
	proc-macro2@1.0.106
	quote@1.0.45
	redox_syscall@0.5.18
	redox_users@0.5.2
	rustix@1.1.2
	rustversion@1.0.22
	scopeguard@1.2.0
	serde@1.0.228
	serde_core@1.0.228
	serde_derive@1.0.228
	serde_spanned@1.0.4
	shlex@1.3.0
	signal-hook@0.3.18
	signal-hook@0.4.4
	signal-hook-mio@0.2.5
	signal-hook-registry@1.4.6
	smallvec@1.15.1
	strsim@0.11.1
	syn@2.0.117
	thiserror@2.0.18
	thiserror-impl@2.0.18
	toml@0.9.12+spec-1.1.0
	toml_datetime@0.7.5+spec-1.1.0
	toml_parser@1.0.9+spec-1.1.0
	toml_writer@1.0.6+spec-1.1.0
	unicode-ident@1.0.22
	unicode-segmentation@1.12.0
	utf8parse@0.2.2
	wasi@0.11.1+wasi-snapshot-preview1
	wasm-bindgen@0.2.105
	wasm-bindgen-macro@0.2.105
	wasm-bindgen-macro-support@0.2.105
	wasm-bindgen-shared@0.2.105
	winapi@0.3.9
	winapi-i686-pc-windows-gnu@0.4.0
	winapi-x86_64-pc-windows-gnu@0.4.0
	windows-core@0.62.2
	windows-implement@0.60.2
	windows-interface@0.59.3
	windows-link@0.2.1
	windows-result@0.4.1
	windows-strings@0.5.1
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
	winnow@0.7.13
"

inherit cargo

DESCRIPTION="Digital clock for the terminal"
HOMEPAGE="https://github.com/Oughie/clock-rs"
SRC_URI="
	https://github.com/Oughie/clock-rs/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
	${CARGO_CRATE_URIS}
"

LICENSE="Apache-2.0"
# Dependent crate licenses
LICENSE+=" MIT MPL-2.0 Unicode-3.0"
SLOT="0"
KEYWORDS="amd64"

QA_FLAGS_IGNORED="usr/bin/.*"
