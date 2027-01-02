# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

CRATES="
	anstream@0.6.13
	anstyle@1.0.6
	anstyle-parse@0.2.3
	anstyle-query@1.0.2
	anstyle-wincon@3.0.2
	ar@0.9.0
	autocfg@1.1.0
	bitflags@1.3.2
	bitflags@2.6.0
	cfg-if@1.0.0
	clap@4.5.1
	clap_builder@4.5.1
	clap_derive@4.5.0
	clap_lex@0.7.0
	colorchoice@1.0.0
	dirs@5.0.1
	dirs-sys@0.4.1
	getrandom@0.2.12
	heck@0.4.1
	hex@0.4.3
	itoa@1.0.10
	lazy_static@1.5.0
	libc@0.2.153
	libredox@0.0.1
	memchr@2.7.1
	minimal-lexical@0.2.1
	nom@7.1.3
	num-complex@0.4.5
	num-integer@0.1.46
	num-traits@0.2.18
	option-ext@0.2.0
	primal-check@0.3.3
	proc-macro2@1.0.78
	quote@1.0.35
	redox_syscall@0.4.1
	redox_users@0.4.4
	rustfft@6.2.0
	ryu@1.0.17
	serde@1.0.197
	serde_derive@1.0.197
	serde_json@1.0.114
	strength_reduce@0.2.4
	strsim@0.11.0
	syn@2.0.51
	thiserror@1.0.57
	thiserror-impl@1.0.57
	transpose@0.2.3
	unicode-ident@1.0.12
	utf8parse@0.2.1
	version_check@0.9.4
	wasi@0.11.0+wasi-snapshot-preview1
	windows-sys@0.48.0
	windows-sys@0.52.0
	windows-targets@0.48.5
	windows-targets@0.52.3
	windows_aarch64_gnullvm@0.48.5
	windows_aarch64_gnullvm@0.52.3
	windows_aarch64_msvc@0.48.5
	windows_aarch64_msvc@0.52.3
	windows_i686_gnu@0.48.5
	windows_i686_gnu@0.52.3
	windows_i686_msvc@0.48.5
	windows_i686_msvc@0.52.3
	windows_x86_64_gnu@0.48.5
	windows_x86_64_gnu@0.52.3
	windows_x86_64_gnullvm@0.48.5
	windows_x86_64_gnullvm@0.52.3
	windows_x86_64_msvc@0.48.5
	windows_x86_64_msvc@0.52.3
"

inherit cargo

DESCRIPTION="Applications for reverse engineering architecture 8051 firmware"
HOMEPAGE="https://github.com/8051Enthusiast/at51"
SRC_URI="
	https://github.com/8051Enthusiast/at51/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz
	${CARGO_CRATE_URIS}
"

LICENSE="MIT"
# Dependent crate licenses
LICENSE+=" Apache-2.0 MPL-2.0 Unicode-DFS-2016"
SLOT="0"
KEYWORDS="amd64"

QA_FLAGS_IGNORED="usr/bin/.*"
