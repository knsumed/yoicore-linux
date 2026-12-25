# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

CRATES="
	aho-corasick@1.1.3
	anyhow@1.0.95
	async-channel@2.3.1
	async-executor@1.13.1
	async-fs@2.1.2
	async-io@2.4.0
	async-lock@3.4.0
	async-net@2.0.0
	async-process@2.3.0
	async-signal@0.2.10
	async-task@4.7.1
	atomic-waker@1.1.2
	autocfg@1.4.0
	bitflags@2.10.0
	block@0.1.6
	blocking@1.6.1
	cairo-rs@0.22.0
	cairo-sys-rs@0.22.0
	cc@1.2.10
	cfg-expr@0.17.2
	cfg-if@1.0.0
	concurrent-queue@2.5.0
	crossbeam-utils@0.8.21
	equivalent@1.0.1
	errno@0.3.10
	event-listener@5.4.0
	event-listener-strategy@0.5.3
	fastrand@2.3.0
	field-offset@0.3.6
	futures@0.3.31
	futures-channel@0.3.31
	futures-core@0.3.31
	futures-executor@0.3.31
	futures-io@0.3.31
	futures-lite@2.6.0
	futures-macro@0.3.31
	futures-sink@0.3.31
	futures-task@0.3.31
	futures-util@0.3.31
	gdk-pixbuf@0.22.0
	gdk-pixbuf-sys@0.22.0
	gdk4@0.11.1
	gdk4-sys@0.11.1
	gettext-rs@0.7.2
	gettext-sys@0.22.5
	gio@0.22.2
	gio-sys@0.22.0
	glib@0.22.3
	glib-macros@0.22.2
	glib-sys@0.22.3
	gobject-sys@0.22.0
	graphene-rs@0.22.0
	graphene-sys@0.22.0
	gsk4@0.11.1
	gsk4-sys@0.11.1
	gtk4@0.11.1
	gtk4-macros@0.11.0
	gtk4-sys@0.11.1
	hashbrown@0.16.0
	heck@0.5.0
	hermit-abi@0.4.0
	indexmap@2.12.0
	io-lifetimes@2.0.4
	itoa@1.0.15
	lazy_static@1.5.0
	libadwaita@0.9.1
	libadwaita-sys@0.9.1
	libc@0.2.169
	linux-raw-sys@0.4.15
	locale_config@0.3.0
	log@0.4.25
	malloc_buf@0.0.6
	matchers@0.1.0
	memchr@2.8.0
	memoffset@0.9.1
	nu-ansi-term@0.46.0
	objc@0.2.7
	objc-foundation@0.1.1
	objc_id@0.1.1
	once_cell@1.20.2
	overload@0.1.1
	pango@0.22.0
	pango-sys@0.22.0
	parking@2.2.1
	pin-project-lite@0.2.16
	pin-utils@0.1.0
	piper@0.2.4
	pkg-config@0.3.32
	polling@3.7.4
	proc-macro-crate@3.4.0
	proc-macro2@1.0.93
	quote@1.0.38
	regex@1.11.1
	regex-automata@0.1.10
	regex-automata@0.4.9
	regex-syntax@0.6.29
	regex-syntax@0.8.5
	rustc_version@0.4.1
	rustix@0.38.43
	ryu@1.0.20
	semver@1.0.25
	serde@1.0.228
	serde_core@1.0.228
	serde_derive@1.0.228
	serde_json@1.0.140
	serde_spanned@0.6.8
	serde_spanned@1.0.3
	sharded-slab@0.1.7
	shlex@1.3.0
	signal-hook-registry@1.4.2
	slab@0.4.9
	smallvec@1.15.1
	smol@2.0.2
	syn@2.0.117
	system-deps@7.0.3
	target-lexicon@0.12.16
	temp-dir@0.1.14
	thiserror@1.0.69
	thiserror-impl@1.0.69
	thread_local@1.1.8
	toml@0.8.19
	toml@0.9.8
	toml_datetime@0.6.8
	toml_datetime@0.7.3
	toml_edit@0.22.22
	toml_edit@0.23.7
	toml_parser@1.0.4
	toml_writer@1.0.4
	tracing@0.1.41
	tracing-attributes@0.1.28
	tracing-core@0.1.33
	tracing-log@0.2.0
	tracing-subscriber@0.3.19
	unicode-ident@1.0.14
	valuable@0.1.1
	version-compare@0.2.0
	vte4@0.10.0
	vte4-sys@0.10.0
	winapi@0.3.9
	winapi-i686-pc-windows-gnu@0.4.0
	winapi-x86_64-pc-windows-gnu@0.4.0
	windows-sys@0.59.0
	windows-targets@0.52.6
	windows_aarch64_gnullvm@0.52.6
	windows_aarch64_msvc@0.52.6
	windows_i686_gnu@0.52.6
	windows_i686_gnullvm@0.52.6
	windows_i686_msvc@0.52.6
	windows_x86_64_gnu@0.52.6
	windows_x86_64_gnullvm@0.52.6
	windows_x86_64_msvc@0.52.6
	winnow@0.6.24
	winnow@0.7.13
"

inherit cargo gnome2-utils meson xdg

DESCRIPTION="Graphical interface for managing Distrobox containers"
HOMEPAGE="https://github.com/ranfdev/DistroShelf"
SRC_URI="
	https://github.com/ranfdev/DistroShelf/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
	${CARGO_CRATE_URIS}
"
S="${WORKDIR}/DistroShelf-${PV}"

LICENSE="GPL-3+"
# Dependent crate licenses
LICENSE+=" Apache-2.0 MIT Unicode-3.0"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	app-containers/distrobox
	dev-libs/glib:2
	gui-libs/gtk:4
	gui-libs/libadwaita:1
	gui-libs/vte:2.91-gtk4
	x11-libs/cairo
"
RDEPEND="${DEPEND}"
BDEPEND="
	dev-libs/appstream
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
