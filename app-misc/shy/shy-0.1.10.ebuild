# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

CRATES="
	arc-swap@0.4.6
	autocfg@1.0.0
	flume@0.7.1
	fuzzy-matcher@0.3.5
	indexmap@1.3.2
	lazy_static@1.4.0
	libc@0.2.69
	numtoa@0.1.0
	redox_syscall@0.1.56
	redox_termios@0.1.1
	signal-hook@0.1.14
	signal-hook-registry@1.2.0
	spin@0.5.2
	termion@1.5.5
	thread_local@1.0.1
"

inherit cargo

DESCRIPTION="Bare-bones SSH launcher"
HOMEPAGE="https://github.com/xvxx/shy"
SRC_URI="
	https://github.com/xvxx/shy/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
	${CARGO_CRATE_URIS}
"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

QA_FLAGS_IGNORED="usr/bin/.*"
