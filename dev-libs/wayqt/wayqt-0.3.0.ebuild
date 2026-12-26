# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit meson

DESCRIPTION="Qt wrapper for the Wayland protocols of wlroots compositors"
HOMEPAGE="https://gitlab.com/desktop-frameworks/wayqt"
SRC_URI="https://gitlab.com/desktop-frameworks/wayqt/-/archive/v${PV}/wayqt-v${PV}.tar.gz -> ${P}.gl.tar.gz"
S="${WORKDIR}/wayqt-v${PV}"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	dev-libs/wayland
	dev-qt/qtbase:6=[gui,wayland]
	dev-qt/qtwayland:6=
"
RDEPEND="${DEPEND}"
BDEPEND="
	dev-util/wayland-scanner
	virtual/pkgconfig
"

src_prepare() {
	default
	# current Meson takes only true or false here
	sed -i -E 's/private_headers: \[[^]]*\]/private_headers: true/' meson.build || die
	# clang 22: a destructor has the name of its structure, not of a typedef
	sed -i -e 's/ScreenFrameBuffer::~ScreenFrameBuffer()/_buffer::~_buffer()/' \
		src/ScreenCopy.cpp || die
	# Qt 6.12: a shell surface no longer has handleExpose()
	sed -i -e 's/sls->handleExpose( .* );/sls->window()->updateExposure();/' \
		src/SessionLockImpl.cpp || die
}
