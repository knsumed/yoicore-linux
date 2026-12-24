# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

RUST_MIN_VER="1.88.0"

CRATES="
	aho-corasick@1.1.4
	anyhow@1.0.102
	ashpd@0.13.9
	async-broadcast@0.7.2
	async-channel@2.5.0
	async-recursion@1.1.1
	async-trait@0.1.89
	autocfg@1.5.0
	bitflags@2.11.0
	block@0.1.6
	bumpalo@3.20.2
	bytes@1.11.1
	cairo-rs@0.22.0
	cairo-sys-rs@0.22.0
	cc@1.2.60
	cfg-expr@0.20.7
	cfg-if@1.0.4
	chacha20@0.10.0
	concurrent-queue@2.5.0
	cpufeatures@0.3.0
	crossbeam-utils@0.8.21
	derivative@2.2.0
	either@1.15.0
	endi@1.1.1
	enumflags2@0.7.12
	enumflags2_derive@0.7.12
	env_logger@0.10.2
	equivalent@1.0.2
	errno@0.3.14
	event-listener@5.4.1
	event-listener-strategy@0.5.4
	fastrand@2.4.1
	fdlimit@0.3.0
	field-offset@0.3.6
	find-msvc-tools@0.1.9
	foldhash@0.1.5
	futures@0.3.32
	futures-channel@0.3.32
	futures-core@0.3.32
	futures-executor@0.3.32
	futures-io@0.3.32
	futures-lite@2.6.1
	futures-macro@0.3.32
	futures-sink@0.3.32
	futures-task@0.3.32
	futures-util@0.3.32
	gdk-pixbuf@0.22.0
	gdk-pixbuf-sys@0.22.0
	gdk4@0.11.2
	gdk4-sys@0.11.2
	getrandom@0.4.2
	gettext-rs@0.7.7
	gettext-sys@0.26.0
	gio@0.22.5
	gio-sys@0.22.0
	glib@0.22.5
	glib-macros@0.22.2
	glib-sys@0.22.3
	gobject-sys@0.22.0
	graphene-rs@0.22.0
	graphene-sys@0.22.0
	gsk4@0.11.1
	gsk4-sys@0.11.1
	gtk4@0.11.2
	gtk4-macros@0.11.0
	gtk4-sys@0.11.2
	hashbrown@0.15.5
	hashbrown@0.17.0
	heck@0.5.0
	hermit-abi@0.5.2
	hex@0.4.3
	humantime@2.3.0
	id-arena@2.3.0
	indexmap@2.14.0
	is-terminal@0.4.17
	itertools@0.14.0
	itoa@1.0.18
	js-sys@0.3.95
	lazy_static@1.5.0
	leb128fmt@0.1.0
	libadwaita@0.9.1
	libadwaita-sys@0.9.1
	libc@0.2.184
	linux-raw-sys@0.12.1
	locale_config@0.3.0
	log@0.4.29
	malloc_buf@0.0.6
	memchr@2.8.0
	memoffset@0.9.1
	mio@1.2.0
	objc@0.2.7
	objc-foundation@0.1.1
	objc_id@0.1.1
	once_cell@1.21.4
	ordered-stream@0.2.0
	os_pipe@1.2.3
	pango@0.22.4
	pango-sys@0.22.0
	parking@2.2.1
	pin-project-lite@0.2.17
	pkg-config@0.3.33
	pretty_env_logger@0.5.0
	prettyplease@0.2.37
	proc-macro-crate@3.5.0
	proc-macro2@1.0.106
	quote@1.0.45
	r-efi@6.0.0
	rand@0.10.1
	rand_core@0.10.0
	regex@1.12.3
	regex-automata@0.4.14
	regex-syntax@0.8.10
	rustc_version@0.4.1
	rustix@1.1.4
	rustversion@1.0.22
	semver@1.0.28
	serde@1.0.228
	serde_core@1.0.228
	serde_derive@1.0.228
	serde_json@1.0.149
	serde_repr@0.1.20
	serde_spanned@1.1.1
	shared_child@1.1.1
	shlex@1.3.0
	sigchld@0.2.4
	signal-hook@0.3.18
	signal-hook-registry@1.4.8
	slab@0.4.12
	smallvec@1.15.1
	socket2@0.6.3
	syn@1.0.109
	syn@2.0.117
	system-deps@7.0.8
	target-lexicon@0.13.3
	temp-dir@0.1.16
	tempfile@3.27.0
	termcolor@1.4.1
	thiserror@1.0.69
	thiserror-impl@1.0.69
	tokio@1.51.1
	toml@1.1.2+spec-1.1.0
	toml_datetime@1.1.1+spec-1.1.0
	toml_edit@0.25.11+spec-1.1.0
	toml_parser@1.1.2+spec-1.1.0
	toml_writer@1.1.1+spec-1.1.0
	tracing@0.1.44
	tracing-attributes@0.1.31
	tracing-core@0.1.36
	uds_windows@1.2.1
	unicode-ident@1.0.24
	unicode-xid@0.2.6
	uuid@1.23.0
	version-compare@0.2.1
	wasi@0.11.1+wasi-snapshot-preview1
	wasip2@1.0.2+wasi-0.2.9
	wasip3@0.4.0+wasi-0.3.0-rc-2026-01-06
	wasm-bindgen@0.2.118
	wasm-bindgen-macro@0.2.118
	wasm-bindgen-macro-support@0.2.118
	wasm-bindgen-shared@0.2.118
	wasm-encoder@0.244.0
	wasm-metadata@0.244.0
	wasmparser@0.244.0
	winapi@0.3.9
	winapi-i686-pc-windows-gnu@0.4.0
	winapi-util@0.1.11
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
	winnow@0.7.15
	winnow@1.0.1
	wit-bindgen@0.51.0
	wit-bindgen-core@0.51.0
	wit-bindgen-rust@0.51.0
	wit-bindgen-rust-macro@0.51.0
	wit-component@0.244.0
	wit-parser@0.244.0
	zbus@5.14.0
	zbus_macros@5.14.0
	zbus_names@4.3.1
	zmij@1.0.21
	zvariant@5.10.0
	zvariant_derive@5.10.0
	zvariant_utils@3.3.0
"

inherit cargo gnome2-utils meson xdg

DESCRIPTION="Convert between different image filetypes and resize them easily"
HOMEPAGE="https://apps.gnome.org/Converter"
SRC_URI="
	https://gitlab.com/adhami3310/Switcheroo/-/archive/v${PV}/Switcheroo-v${PV}.tar.bz2
	${CARGO_CRATE_URIS}
"
S="${WORKDIR}/Switcheroo-v${PV}"

LICENSE="GPL-3"
# Dependent crate licenses
LICENSE+=" Apache-2.0 MIT Unicode-3.0 ZLIB"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	dev-libs/glib:2
	gui-libs/gtk:4
	gui-libs/libadwaita:1
	media-libs/libheif
	x11-libs/cairo
"
RDEPEND="
	${DEPEND}
	app-text/ghostscript-gpl
	media-gfx/imagemagick
"
BDEPEND="
	dev-libs/appstream
	dev-util/blueprint-compiler
	dev-util/desktop-file-utils
	dev-util/gtk-update-icon-cache
	sys-devel/gettext
	virtual/pkgconfig
"

QA_FLAGS_IGNORED="usr/bin/.*"

src_configure() {
	meson_src_configure
	# upstream sets CARGO_HOME to this directory: point it to the vendored crates
	ln -s "${CARGO_HOME}" "${BUILD_DIR}/cargo-home" || die
}

src_compile() {
	meson_src_compile
}

src_install() {
	meson_src_install
}

pkg_postinst() {
	xdg_pkg_postinst
	gnome2_schemas_update
}

pkg_postrm() {
	xdg_pkg_postrm
	gnome2_schemas_update
}
