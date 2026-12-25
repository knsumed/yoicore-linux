# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8


CRATES="
	aho-corasick@1.0.2
	anstyle@1.0.1
	anyhow@1.0.52
	autocfg@1.1.0
	bitflags@1.3.2
	cfg-if@1.0.0
	clap@4.3.11
	clap_builder@4.3.11
	clap_lex@0.5.0
	console@0.15.8
	encode_unicode@0.3.6
	errno@0.3.9
	getrandom@0.2.4
	hermit-abi@0.3.9
	io-lifetimes@1.0.11
	lazy_static@1.4.0
	libc@0.2.158
	linux-raw-sys@0.3.8
	memchr@2.5.0
	memoffset@0.7.1
	nix@0.26.2
	regex@1.9.1
	regex-automata@0.3.2
	regex-syntax@0.7.3
	rustix@0.37.27
	socket2@0.5.7
	static_assertions@1.1.0
	terminal_size@0.2.6
	unicode-width@0.1.9
	uuid@1.4.0
	wasi@0.10.2+wasi-snapshot-preview1
	windows-sys@0.48.0
	windows-sys@0.52.0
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
"

inherit cargo

DESCRIPTION="Auto reloading for projects supporting systemd socket activation"
HOMEPAGE="https://github.com/mitsuhiko/systemfd"
SRC_URI="
	https://github.com/mitsuhiko/systemfd/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz
	${CARGO_CRATE_URIS}
"

LICENSE="Apache-2.0"
# Dependent crate licenses
LICENSE+=" MIT"
SLOT="0"
KEYWORDS="amd64"

QA_FLAGS_IGNORED="usr/bin/.*"
