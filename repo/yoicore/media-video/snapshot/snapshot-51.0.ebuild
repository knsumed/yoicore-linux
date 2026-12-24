# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

RUST_MIN_VER="1.93.0"

CRATES="
	aho-corasick@1.1.5
	allocator-api2@0.2.21
	anyhow@1.0.104
	ashpd@0.13.13
	async-broadcast@0.7.2
	async-channel@2.5.0
	async-executor@1.14.0
	async-io@2.6.0
	async-lock@3.4.2
	async-process@2.5.0
	async-recursion@1.1.1
	async-signal@0.2.14
	async-task@4.7.1
	async-trait@0.1.92
	atomic-waker@1.1.2
	atomic_refcell@0.1.14
	autocfg@1.5.1
	bitflags@2.13.1
	block@0.1.6
	blocking@1.7.0
	bumpalo@3.20.3
	cairo-rs@0.22.0
	cairo-sys-rs@0.22.0
	cc@1.4.4
	cfg-expr@0.20.9
	cfg-if@1.0.4
	concurrent-queue@2.5.0
	crossbeam-utils@0.8.22
	either@1.18.0
	endi@1.1.1
	enumflags2@0.7.12
	enumflags2_derive@0.7.12
	equivalent@1.0.2
	errno@0.3.14
	event-listener@5.4.2
	event-listener-strategy@0.5.4
	fastrand@2.5.0
	field-offset@0.3.6
	find-msvc-tools@0.1.11
	foldhash@0.2.0
	formatx@0.4.2
	futures-channel@0.3.34
	futures-core@0.3.34
	futures-executor@0.3.34
	futures-io@0.3.34
	futures-lite@2.6.1
	futures-macro@0.3.34
	futures-task@0.3.34
	futures-util@0.3.34
	g2gen@1.2.2
	g2p@1.2.2
	g2poly@1.2.2
	gdk-pixbuf@0.22.0
	gdk-pixbuf-sys@0.22.0
	gdk4@0.11.4
	gdk4-sys@0.11.4
	gdk4-wayland@0.11.4
	gdk4-wayland-sys@0.11.0
	gdk4-x11@0.11.4
	gdk4-x11-sys@0.11.0
	getrandom@0.4.3
	gettext-rs@0.8.0
	gettext-sys@0.27.0
	gio@0.22.8
	gio-sys@0.22.8
	glib@0.22.8
	glib-macros@0.22.6
	glib-sys@0.22.8
	gobject-sys@0.22.6
	graphene-rs@0.22.8
	graphene-sys@0.22.8
	gsk4@0.11.4
	gsk4-sys@0.11.4
	gstreamer@0.25.3
	gstreamer-audio@0.25.3
	gstreamer-audio-sys@0.25.3
	gstreamer-base@0.25.3
	gstreamer-base-sys@0.25.3
	gstreamer-pbutils@0.25.2
	gstreamer-pbutils-sys@0.25.2
	gstreamer-sys@0.25.2
	gstreamer-video@0.25.3
	gstreamer-video-sys@0.25.3
	gtk4@0.11.4
	gtk4-macros@0.11.4
	gtk4-sys@0.11.4
	hashbrown@0.16.1
	hashbrown@0.17.1
	heck@0.5.0
	hermit-abi@0.5.2
	hex@0.4.3
	indexmap@2.14.0
	itertools@0.15.0
	js-sys@0.3.104
	kstring@2.0.2
	lazy_static@1.5.0
	libadwaita@0.9.2
	libadwaita-sys@0.9.2
	libc@0.2.189
	libglycin-gtk4-rebind@0.2.0-beta
	libglycin-gtk4-rebind-sys@0.2.0-beta
	libglycin-rebind@0.2.0-beta
	libglycin-rebind-sys@0.2.0-beta
	linux-raw-sys@0.12.1
	locale_config@0.3.0
	log@0.4.34
	lru@0.16.4
	malloc_buf@0.0.6
	memchr@2.8.3
	memoffset@0.9.1
	muldiv@1.0.1
	nu-ansi-term@0.50.3
	num-integer@0.1.47
	num-rational@0.4.2
	num-traits@0.2.19
	objc@0.2.7
	objc-foundation@0.1.1
	objc_id@0.1.1
	once_cell@1.21.4
	option-operations@0.6.1
	ordered-stream@0.2.0
	pango@0.22.8
	pango-sys@0.22.0
	parking@2.2.1
	pastey@0.2.3
	pin-project-lite@0.2.17
	piper@0.2.5
	pkg-config@0.3.34
	polling@3.11.0
	proc-macro-crate@3.5.0
	proc-macro2@1.0.107
	quote@1.0.47
	r-efi@6.0.0
	regex@1.13.1
	regex-automata@0.4.18
	regex-syntax@0.8.11
	rqrr@0.10.1
	rustc_version@0.4.1
	rustix@1.1.4
	rustversion@1.0.23
	semver@1.0.28
	serde@1.0.229
	serde_core@1.0.229
	serde_derive@1.0.229
	serde_repr@0.1.21
	serde_spanned@1.1.1
	sharded-slab@0.1.7
	shlex@2.0.1
	signal-hook-registry@1.4.8
	slab@0.4.12
	smallvec@1.15.2
	static_assertions@1.1.0
	syn@2.0.119
	syn@3.0.4
	system-deps@7.0.8
	target-lexicon@0.13.5
	temp-dir@0.1.16
	tempfile@3.27.0
	thiserror@2.0.20
	thiserror-impl@2.0.20
	thread_local@1.1.10
	toml@1.1.4+spec-1.1.0
	toml_datetime@1.1.1+spec-1.1.0
	toml_edit@0.25.13+spec-1.1.0
	toml_parser@1.1.3+spec-1.1.0
	toml_writer@1.1.2+spec-1.1.0
	tracing@0.1.44
	tracing-attributes@0.1.31
	tracing-core@0.1.36
	tracing-log@0.2.0
	tracing-subscriber@0.3.23
	uds_windows@1.2.1
	unicode-ident@1.0.24
	uuid@1.25.0
	valuable@0.1.1
	version-compare@0.2.1
	wasm-bindgen@0.2.127
	wasm-bindgen-macro@0.2.127
	wasm-bindgen-macro-support@0.2.127
	wasm-bindgen-shared@0.2.127
	winapi@0.3.9
	winapi-i686-pc-windows-gnu@0.4.0
	winapi-x86_64-pc-windows-gnu@0.4.0
	windows-link@0.2.1
	windows-sys@0.61.2
	winnow@1.0.4
	x11-dl@2.21.0
	zbus@5.19.0
	zbus_macros@5.19.0
	zbus_names@4.3.4
	zcheapstr@1.1.0
	zvariant@5.15.0
	zvariant_derive@5.15.0
	zvariant_utils@4.2.0
"

inherit cargo gnome2-utils meson xdg

DESCRIPTION="Take pictures and videos"
HOMEPAGE="https://apps.gnome.org/Snapshot"
SRC_URI="
	https://download.gnome.org/sources/snapshot/51/snapshot-${PV}.tar.xz
	${CARGO_CRATE_URIS}
"

LICENSE="GPL-3+"
# Dependent crate licenses
LICENSE+=" Apache-2.0 ISC MIT Unicode-3.0 ZLIB"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	dev-libs/glib:2
	gui-libs/gtk:4
	gui-libs/libadwaita:1
	media-libs/glycin
	media-libs/gst-plugins-bad:1.0
	media-libs/gst-plugins-good:1.0
	media-libs/gstreamer:1.0
	x11-libs/cairo
"
RDEPEND="
	${DEPEND}
	media-plugins/gst-plugin-gtk4
	media-video/pipewire[gstreamer]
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
