# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

CRATES="
	autocfg@1.1.0
	bit-set@0.5.2
	bit-vec@0.6.3
	bitflags@1.3.2
	byte-strings@0.2.2
	byte-strings-proc_macros@0.2.2
	cc@1.0.73
	cfg-if@0.1.10
	cfg-if@1.0.0
	chrono@0.4.19
	codespan-reporting@0.11.1
	dirs@2.0.2
	dirs-sys@0.3.7
	errno@0.2.8
	errno-dragonfly@0.1.2
	erupt@0.22.0+204
	fnv@1.0.7
	fs4@0.6.2
	getrandom@0.1.16
	getrandom@0.2.7
	hashbrown@0.12.3
	hexf-parse@0.2.1
	indexmap@1.9.1
	io-lifetimes@0.7.2
	libc@0.2.126
	libloading@0.7.3
	linux-raw-sys@0.0.46
	log@0.4.17
	memchr@2.5.0
	memoffset@0.6.5
	mortal@0.2.3
	naga@0.9.0
	nix@0.23.1
	nix@0.24.2
	nom@5.1.2
	num-integer@0.1.45
	num-traits@0.2.15
	phf@0.8.0
	phf_codegen@0.8.0
	phf_generator@0.8.0
	phf_shared@0.8.0
	ppv-lite86@0.2.16
	proc-macro2@1.0.40
	quote@1.0.20
	rand@0.7.3
	rand_chacha@0.2.2
	rand_core@0.5.1
	rand_hc@0.2.0
	rand_pcg@0.2.1
	redox_syscall@0.2.13
	redox_users@0.4.3
	rustc-hash@1.1.0
	rustix@0.35.7
	siphasher@0.3.10
	smallstr@0.2.0
	smallvec@1.9.0
	spirv@0.2.0+1.5.4
	syn@1.0.98
	termcolor@1.1.3
	terminfo@0.7.3
	thiserror@1.0.31
	thiserror-impl@1.0.31
	time@0.1.44
	tinyvec@1.6.0
	tinyvec_macros@0.1.0
	unicode-ident@1.0.2
	unicode-normalization@0.1.21
	unicode-width@0.1.9
	unicode-xid@0.2.3
	version_check@0.9.4
	wasi@0.10.0+wasi-snapshot-preview1
	wasi@0.11.0+wasi-snapshot-preview1
	wasi@0.9.0+wasi-snapshot-preview1
	winapi@0.3.9
	winapi-i686-pc-windows-gnu@0.4.0
	winapi-util@0.1.5
	winapi-x86_64-pc-windows-gnu@0.4.0
	windows-sys@0.36.1
	windows_aarch64_msvc@0.36.1
	windows_i686_gnu@0.36.1
	windows_i686_msvc@0.36.1
	windows_x86_64_gnu@0.36.1
	windows_x86_64_msvc@0.36.1
"

inherit cargo

DESCRIPTION="Vulkan compute tool for testing video memory stability"
HOMEPAGE="https://github.com/GpuZelenograd/memtest_vulkan"
SRC_URI="
	https://github.com/GpuZelenograd/memtest_vulkan/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
	${CARGO_CRATE_URIS}
"

LICENSE="ZLIB"
# Dependent crate licenses
LICENSE+=" Apache-2.0 CC0-1.0 ISC MIT Unicode-DFS-2016 WTFPL-2"
SLOT="0"
KEYWORDS="amd64"

QA_FLAGS_IGNORED="usr/bin/.*"
