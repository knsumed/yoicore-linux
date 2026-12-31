# Copyright 1999-2024 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=7

inherit flag-o-matic xdg

DESCRIPTION="Open source polyphonic software synthesizer with lots of modulation"
HOMEPAGE="https://tytel.org/helm/"
SRC_URI="https://github.com/mtytel/helm/archive/v${PV}.tar.gz -> ${P}.tar.gz"

LICENSE="GPL-3+"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	media-libs/alsa-lib
	media-libs/freetype
	media-libs/lv2
	virtual/jack
	virtual/opengl
	x11-libs/libX11
	x11-libs/libXcursor
	x11-libs/libXext
	x11-libs/libXinerama
	x11-libs/libXrandr"
RDEPEND="${DEPEND}
	!app-admin/helm
"

DOCS=( changelog README.md )

PATCHES=(
	"${FILESDIR}/${P}-nomancompress.patch"
	"${FILESDIR}/${P}-fix-gcc91.patch"
	"${FILESDIR}/${P}-musl.patch"
)

src_prepare() {
	default
	# Clang rejects this unused template constructor.
	sed -i -z 's/    template <int numLayouts>\r\n    AudioPluginInstance (const short [^\n]*\n//' \
		JUCE/modules/juce_audio_processors/processors/juce_AudioPluginInstance.h || die
	# FreeType 2.13.3 made both unsigned
	sed -i -E 's/const (short|char)\* const (contours|tags) = outline/const unsigned \1* const \2 = outline/' \
		JUCE/modules/juce_graphics/native/juce_freetype_Fonts.cpp || die
	# yoiCore: do not crash where there is no ALSA sequencer
	sed -i -E 's/^( +)(snd_seq_(nonblock|set_client_name) \(handle,|clientId = snd_seq_client_id)/\1if (handle != nullptr) \2/' \
		JUCE/modules/juce_audio_devices/native/juce_linux_Midi.cpp || die
	sed -e "s|/usr/lib/|/usr/$(get_libdir)/|" -i Makefile || die "Failed to fix libdir"
	sed -e "s|^\(CHANGES.*\)/|\1-${PVR}|" -i Makefile || die "Failed to fix doc path"
}

src_compile() {
	# yoiCore: JUCE copies empty arrays with memcpy(NULL, ..., 0); clang then drops the checks
	# for empty ones and helm crashed at start
	append-flags -fno-delete-null-pointer-checks
	emake PREFIX=/usr all
}

