# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

# Kew 4.1.2 doesn't work with dbus on some configurations, please use "media-sound/kew -dbus" if dbus is not detected
# If you have a loop at launch, use "kew path xxxx" before starting "kew"

EAPI=8

inherit toolchain-funcs xdg

DESCRIPTION="kew (/kju:/) is a command-line music player for Linux"
HOMEPAGE="https://github.com/ravachol/kew"
SRC_URI="https://github.com/ravachol/kew/archive/v${PV}.tar.gz -> ${P}.tar.gz"
LICENSE="GPL-2"
# Bundled programs
LICENSE+=" MIT || ( Unlicense MIT-0 )"
SLOT="0"
KEYWORDS="amd64"
IUSE="+dbus"

DEPEND="dev-libs/glib:2
media-gfx/chafa
media-libs/faad2
media-libs/libogg
media-libs/libvorbis
media-libs/opus
media-libs/opusfile
media-libs/taglib:=
sci-libs/fftw:3.0=
virtual/zlib:="
RDEPEND="${DEPEND}"
BDEPEND="virtual/pkgconfig"

src_prepare() {
	default
	sed -e "/^CFLAGS += -Wall/s/$/ ${CFLAGS}/" \
	-e "/^LDFLAGS/s/$/ ${LDFLAGS}/" \
	-e "/^LIBS/s/$/ ${LDFLAGS}/" \
	-i Makefile || die
}

src_compile() {
	emake CC="$(tc-getCC)" CXX="$(tc-getCXX)" PKG_CONFIG="$(tc-getPKG_CONFIG)" \
		PREFIX="${EPREFIX}"/usr \
		USE_DBUS="$(usex dbus 1 0)" USE_FAAD=1
}

src_install()
{
	emake DESTDIR="${D}" PREFIX="${EPREFIX}"/usr install
}
