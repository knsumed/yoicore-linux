# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

COMMIT="dae15018c84c4f0feaf498d3676271ca0e3bec44"

RUST_MIN_VER="1.75.0"

CRATES="
	addr2line@0.21.0
	adler@1.0.2
	aho-corasick@1.1.3
	anstream@0.6.14
	anstyle@1.0.7
	anstyle-parse@0.2.4
	anstyle-query@1.0.3
	anstyle-wincon@3.0.3
	anyhow@1.0.86
	async-stream@0.3.6
	async-stream-impl@0.3.6
	atty@0.2.14
	autocfg@1.3.0
	backtrace@0.3.71
	bitflags@2.5.0
	bytes@1.6.0
	cc@1.0.98
	cfg-if@1.0.0
	clap@4.5.4
	clap_builder@4.5.2
	clap_derive@4.5.4
	clap_lex@0.7.0
	colorchoice@1.0.1
	derive_more@2.0.1
	derive_more-impl@2.0.1
	dirs@3.0.2
	dirs-sys@0.3.7
	either@1.15.0
	env_logger@0.9.3
	futures-core@0.3.31
	futures-lite@2.6.1
	getrandom@0.2.15
	gimli@0.28.1
	hashbrown@0.12.3
	heck@0.5.0
	hermit-abi@0.1.19
	humantime@2.1.0
	hyprland@0.4.0-beta.3
	hyprland-macros@0.4.0-beta.3
	indexmap@1.9.3
	is_terminal_polyfill@1.70.0
	itertools@0.10.5
	itoa@1.0.11
	libc@0.2.155
	libredox@0.1.3
	lockfile@0.3.0
	log@0.4.21
	memchr@2.7.2
	miniz_oxide@0.7.3
	mio@0.8.11
	object@0.32.2
	once_cell@1.19.0
	pastey@0.1.1
	pin-project-lite@0.2.14
	proc-macro2@1.0.84
	quote@1.0.36
	redox_users@0.4.5
	regex@1.10.4
	regex-automata@0.4.6
	regex-syntax@0.8.3
	rustc-demangle@0.1.24
	ryu@1.0.18
	serde@1.0.203
	serde_derive@1.0.203
	serde_json@1.0.117
	serde_repr@0.1.19
	signal-hook@0.3.17
	signal-hook-registry@1.4.2
	socket2@0.5.7
	strsim@0.11.1
	syn@2.0.66
	termcolor@1.4.1
	thiserror@1.0.61
	thiserror-impl@1.0.61
	tokio@1.37.0
	tokio-macros@2.2.0
	toml@0.5.11
	unicode-ident@1.0.12
	unicode-xid@0.2.6
	utf8parse@0.2.1
	wasi@0.11.0+wasi-snapshot-preview1
	winapi@0.3.9
	winapi-i686-pc-windows-gnu@0.4.0
	winapi-util@0.1.8
	winapi-x86_64-pc-windows-gnu@0.4.0
	windows-sys@0.48.0
	windows-sys@0.52.0
	windows-targets@0.48.5
	windows-targets@0.52.5
	windows_aarch64_gnullvm@0.48.5
	windows_aarch64_gnullvm@0.52.5
	windows_aarch64_msvc@0.48.5
	windows_aarch64_msvc@0.52.5
	windows_i686_gnu@0.48.5
	windows_i686_gnu@0.52.5
	windows_i686_gnullvm@0.52.5
	windows_i686_msvc@0.48.5
	windows_i686_msvc@0.52.5
	windows_x86_64_gnu@0.48.5
	windows_x86_64_gnu@0.52.5
	windows_x86_64_gnullvm@0.48.5
	windows_x86_64_gnullvm@0.52.5
	windows_x86_64_msvc@0.48.5
	windows_x86_64_msvc@0.52.5
"

declare -A GIT_CRATES=(
	[swayipc]='https://github.com/pierrechevalier83/swayipc-rs;f221e36176a4e88352f129d2883a00b18eb75071;swayipc-rs-%commit%/blocking'
	[swayipc-types]='https://github.com/pierrechevalier83/swayipc-rs;f221e36176a4e88352f129d2883a00b18eb75071;swayipc-rs-%commit%/types'
)

inherit cargo

DESCRIPTION="Workspaces with icons of their programs, for Sway and Hyprland"
HOMEPAGE="https://github.com/pierrechevalier83/workstyle"
SRC_URI="
	https://github.com/pierrechevalier83/workstyle/archive/${COMMIT}.tar.gz -> ${P}.gh.tar.gz
	${CARGO_CRATE_URIS}
"
S="${WORKDIR}/workstyle-${COMMIT}"

LICENSE="MIT"
# Dependent crate licenses
LICENSE+=" Apache-2.0 GPL-3+ Unicode-DFS-2016"
SLOT="0"
KEYWORDS="amd64"

QA_FLAGS_IGNORED="usr/bin/.*"
