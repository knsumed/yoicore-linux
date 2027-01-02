# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

RUST_MIN_VER="1.82.0"

CRATES="
	aho-corasick@1.1.4
	anstream@0.6.21
	anstyle@1.0.13
	anstyle-parse@0.2.7
	anstyle-query@1.1.5
	anstyle-wincon@3.0.11
	async-stream@0.3.6
	async-stream-impl@0.3.6
	autocfg@1.5.0
	bitflags@1.3.2
	bytes@1.11.1
	cc@1.2.55
	cfg-if@1.0.4
	clap@4.5.58
	clap_builder@4.5.58
	clap_derive@4.5.55
	clap_lex@1.0.0
	colorchoice@1.0.4
	convert_case@0.10.0
	derive_more@2.1.1
	derive_more-impl@2.1.1
	either@1.15.0
	equivalent@1.0.2
	errno@0.3.14
	find-msvc-tools@0.1.9
	futures-core@0.3.31
	futures-lite@2.6.1
	hashbrown@0.16.1
	heck@0.5.0
	hyprland@0.4.0-beta.3
	hyprland-macros@0.4.0-beta.3
	indexmap@2.13.0
	inotify@0.10.2
	inotify-sys@0.1.5
	is_terminal_polyfill@1.70.2
	itoa@1.0.17
	libc@0.2.181
	memchr@2.8.0
	memoffset@0.6.5
	mio@1.1.1
	nix@0.23.2
	once_cell_polyfill@1.70.2
	pastey@0.1.1
	pin-project-lite@0.2.16
	proc-macro2@1.0.106
	quote@1.0.44
	regex@1.12.3
	regex-automata@0.4.14
	regex-syntax@0.8.9
	rustc_version@0.4.1
	semver@1.0.27
	serde@1.0.228
	serde_core@1.0.228
	serde_derive@1.0.228
	serde_json@1.0.149
	serde_repr@0.1.20
	serde_spanned@0.6.9
	shlex@1.3.0
	signal-hook@0.3.18
	signal-hook-registry@1.4.8
	single-instance@0.3.3
	socket2@0.6.2
	strfmt@0.2.5
	strsim@0.11.1
	syn@2.0.115
	thiserror@1.0.69
	thiserror-impl@1.0.69
	tokio@1.49.0
	tokio-macros@2.6.0
	toml@0.7.8
	toml_datetime@0.6.11
	toml_edit@0.19.15
	unicode-ident@1.0.23
	unicode-segmentation@1.12.0
	unicode-xid@0.2.6
	utf8parse@0.2.2
	wasi@0.11.1+wasi-snapshot-preview1
	widestring@0.4.3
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
	winnow@0.5.40
	xdg@2.5.2
	zmij@1.0.21
"

inherit cargo

DESCRIPTION="Rename Hyprland workspaces with icons of their applications"
HOMEPAGE="https://github.com/hyprland-community/hyprland-autoname-workspaces"
SRC_URI="
	https://github.com/hyprland-community/hyprland-autoname-workspaces/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz
	${CARGO_CRATE_URIS}
"

LICENSE="ISC"
# Dependent crate licenses
LICENSE+=" GPL-3+ MIT Unicode-3.0"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	gui-wm/hyprland
"

QA_FLAGS_IGNORED="usr/bin/.*"
