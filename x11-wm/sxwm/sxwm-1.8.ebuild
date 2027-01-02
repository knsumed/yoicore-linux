# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit desktop toolchain-funcs

DESCRIPTION="Minimal dynamic tiling window manager for X11, configured with a text file"
HOMEPAGE="https://github.com/uint23/sxwm"
SRC_URI="https://github.com/uint23/sxwm/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	x11-libs/libX11
	x11-libs/libXcursor
	x11-libs/libXinerama
"
RDEPEND="
	${DEPEND}
	x11-misc/wm-session
"

DOCS=( README.md default_sxwmrc )

src_prepare() {
	default
	# the configuration used when the user has none
	sed -i -e 's:/usr/local/share/sxwmrc:/usr/share/sxwmrc:' parser.c || die
	sed -i -e 's/ -O2//' -e 's:-I/usr/X11R6/include:$(EXTRA_CFLAGS):' \
		-e 's:-L/usr/X11R6/lib:$(EXTRA_LDFLAGS):' Makefile || die
}

src_compile() {
	emake CC="$(tc-getCC)" EXTRA_CFLAGS="${CFLAGS}" EXTRA_LDFLAGS="${LDFLAGS}"
}

src_install() {
	dobin sxwm
	insinto /usr/share
	newins default_sxwmrc sxwmrc
	# yoiCore: upstream ships no session file
	make_session_desktop sxwm wm-session -s tint2 sxwm sxwm
	einstalldocs
}
