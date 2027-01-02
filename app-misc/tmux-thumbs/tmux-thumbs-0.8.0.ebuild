# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

CRATES="
	aho-corasick@0.7.18
	ansi_term@0.12.1
	atty@0.2.14
	base64@0.13.1
	bitflags@1.3.2
	clap@2.34.0
	hermit-abi@0.1.19
	lazy_static@1.4.0
	libc@0.2.126
	memchr@2.5.0
	numtoa@0.1.0
	redox_syscall@0.2.13
	redox_termios@0.1.2
	regex@1.7.1
	regex-syntax@0.6.28
	strsim@0.8.0
	termion@1.5.6
	textwrap@0.11.0
	unicode-width@0.1.10
	vec_map@0.8.2
	winapi@0.3.9
	winapi-i686-pc-windows-gnu@0.4.0
	winapi-x86_64-pc-windows-gnu@0.4.0
"

inherit cargo

DESCRIPTION="Copy and paste hints for tmux, in the style of vimium"
HOMEPAGE="https://github.com/fcsonline/tmux-thumbs"
SRC_URI="
	https://github.com/fcsonline/tmux-thumbs/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz
	${CARGO_CRATE_URIS}
"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	app-misc/tmux
"

QA_FLAGS_IGNORED="usr/bin/.*"

src_install() {
	cargo_src_install
	insinto /usr/share/tmux-plugins/tmux-thumbs
	doins tmux-thumbs.tmux tmux-thumbs.sh
	einstalldocs
}
