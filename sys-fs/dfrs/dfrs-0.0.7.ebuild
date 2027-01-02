# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

CRATES="
	aho-corasick@0.7.15
	ansi_term@0.11.0
	anyhow@1.0.38
	atty@0.2.14
	bitflags@1.2.1
	cc@1.0.66
	cfg-if@1.0.0
	clap@2.33.3
	colored@2.0.0
	env_logger@0.8.2
	heck@0.3.2
	hermit-abi@0.1.18
	humantime@2.1.0
	lazy_static@1.4.0
	libc@0.2.83
	log@0.4.14
	memchr@2.3.4
	nix@0.19.1
	once_cell@1.5.2
	proc-macro-error@1.0.4
	proc-macro-error-attr@1.0.4
	proc-macro2@1.0.24
	quote@1.0.8
	regex@1.4.3
	regex-syntax@0.6.22
	strsim@0.8.0
	structopt@0.3.21
	structopt-derive@0.4.14
	strum@0.20.0
	strum_macros@0.20.1
	syn@1.0.60
	termcolor@1.1.2
	textwrap@0.11.0
	thread_local@1.1.2
	unicode-segmentation@1.7.1
	unicode-width@0.1.8
	unicode-xid@0.2.1
	vec_map@0.8.2
	version_check@0.9.2
	winapi@0.3.9
	winapi-i686-pc-windows-gnu@0.4.0
	winapi-util@0.1.5
	winapi-x86_64-pc-windows-gnu@0.4.0
"

inherit cargo

DESCRIPTION="Display file system space usage using graphs and colors"
HOMEPAGE="https://github.com/anthraxx/dfrs"
SRC_URI="
	https://github.com/anthraxx/dfrs/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz
	${CARGO_CRATE_URIS}
"

LICENSE="MIT"
# Dependent crate licenses
LICENSE+=" MPL-2.0"
SLOT="0"
KEYWORDS="amd64"

QA_FLAGS_IGNORED="usr/bin/.*"
