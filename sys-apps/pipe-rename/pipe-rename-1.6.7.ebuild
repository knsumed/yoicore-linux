# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

CRATES="
	aho-corasick@1.0.1
	ansi_term@0.12.1
	anyhow@1.0.71
	assert_cmd@1.0.8
	atty@0.2.14
	autocfg@1.1.0
	bitflags@1.3.2
	bstr@0.2.17
	cc@1.0.79
	cfg-if@1.0.0
	clap@3.2.25
	clap_derive@3.2.25
	clap_lex@0.2.4
	console@0.11.3
	dialoguer@0.6.2
	diff@0.1.13
	difference@2.0.0
	difflib@0.4.0
	doc-comment@0.3.3
	either@1.8.1
	encode_unicode@0.3.6
	errno@0.3.1
	errno-dragonfly@0.1.2
	fastrand@1.9.0
	float-cmp@0.8.0
	glob@0.3.1
	hashbrown@0.12.3
	heck@0.4.1
	hermit-abi@0.1.19
	hermit-abi@0.3.1
	indexmap@1.9.3
	instant@0.1.12
	io-lifetimes@1.0.11
	itertools@0.10.5
	itoa@1.0.6
	lazy_static@1.4.0
	libc@0.2.144
	linux-raw-sys@0.3.8
	memchr@2.5.0
	normalize-line-endings@0.3.0
	num-traits@0.2.15
	once_cell@1.17.2
	os_str_bytes@6.5.0
	predicates@1.0.8
	predicates@2.1.5
	predicates-core@1.0.6
	predicates-tree@1.0.9
	proc-macro-error@1.0.4
	proc-macro-error-attr@1.0.4
	proc-macro2@1.0.59
	quote@1.0.28
	redox_syscall@0.3.5
	regex@1.8.3
	regex-automata@0.1.10
	regex-syntax@0.7.2
	rustix@0.37.19
	ryu@1.0.13
	serde@1.0.163
	serde_derive@1.0.163
	serde_json@1.0.96
	shell-words@1.1.0
	strsim@0.10.0
	subprocess@0.2.9
	syn@1.0.109
	syn@2.0.18
	tempfile@3.5.0
	termcolor@1.2.0
	terminal_size@0.1.17
	termios@0.3.3
	termtree@0.4.1
	textwrap@0.16.0
	thiserror@1.0.40
	thiserror-impl@1.0.40
	unicode-ident@1.0.9
	unicode-width@0.1.10
	version_check@0.9.4
	wait-timeout@0.2.0
	wild@2.1.0
	winapi@0.3.9
	winapi-i686-pc-windows-gnu@0.4.0
	winapi-util@0.1.5
	winapi-x86_64-pc-windows-gnu@0.4.0
	windows-sys@0.45.0
	windows-sys@0.48.0
	windows-targets@0.42.2
	windows-targets@0.48.0
	windows_aarch64_gnullvm@0.42.2
	windows_aarch64_gnullvm@0.48.0
	windows_aarch64_msvc@0.42.2
	windows_aarch64_msvc@0.48.0
	windows_i686_gnu@0.42.2
	windows_i686_gnu@0.48.0
	windows_i686_msvc@0.42.2
	windows_i686_msvc@0.48.0
	windows_x86_64_gnu@0.42.2
	windows_x86_64_gnu@0.48.0
	windows_x86_64_gnullvm@0.42.2
	windows_x86_64_gnullvm@0.48.0
	windows_x86_64_msvc@0.42.2
	windows_x86_64_msvc@0.48.0
"

inherit cargo

DESCRIPTION="Rename your files using your favorite text editor"
HOMEPAGE="https://github.com/marcusbuffett/pipe-rename"
SRC_URI="
	https://github.com/marcusbuffett/pipe-rename/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz
	${CARGO_CRATE_URIS}
"

LICENSE="MIT"
# Dependent crate licenses
LICENSE+=" Apache-2.0 BSD Unicode-DFS-2016"
SLOT="0"
KEYWORDS="amd64"

QA_FLAGS_IGNORED="usr/bin/.*"
