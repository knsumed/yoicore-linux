# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

CRATES="
	daemonize@0.5.0
	deranged@0.3.11
	equivalent@1.0.1
	error-chain@0.12.4
	getopts@0.2.21
	glob@0.3.1
	hashbrown@0.14.3
	hostname@0.3.1
	indexmap@2.2.6
	itoa@1.0.11
	libc@0.2.153
	log@0.4.21
	match_cfg@0.1.0
	memchr@2.7.2
	num-conv@0.1.0
	num_threads@0.1.7
	powerfmt@0.2.0
	proc-macro2@1.0.81
	quote@1.0.36
	serde@1.0.198
	serde_derive@1.0.198
	serde_spanned@0.6.5
	simplelog@0.12.2
	syn@2.0.59
	syslog@6.1.0
	termcolor@1.4.1
	time@0.3.36
	time-core@0.1.2
	time-macros@0.2.18
	toml@0.8.12
	toml_datetime@0.6.5
	toml_edit@0.22.9
	unicode-ident@1.0.12
	unicode-width@0.1.11
	version_check@0.9.4
	winapi@0.3.9
	winapi-i686-pc-windows-gnu@0.4.0
	winapi-util@0.1.6
	winapi-x86_64-pc-windows-gnu@0.4.0
	winnow@0.6.6
"

inherit cargo

DESCRIPTION="Ambient Light Sensor Daemon for Linux"
HOMEPAGE="https://github.com/mikhail-m1/illuminanced"
SRC_URI="
	https://github.com/mikhail-m1/illuminanced/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz
	${CARGO_CRATE_URIS}
"

LICENSE="GPL-3+"
# Dependent crate licenses
LICENSE+=" MIT Unicode-DFS-2016"
SLOT="0"
KEYWORDS="amd64"

QA_FLAGS_IGNORED="usr/bin/.*"
