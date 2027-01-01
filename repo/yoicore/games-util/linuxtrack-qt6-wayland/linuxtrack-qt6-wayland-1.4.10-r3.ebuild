# Copyright 2025 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit cmake udev xdg

DESCRIPTION="Modernized fork of Linuxtrack headtracking software"
HOMEPAGE="https://github.com/StarTuz/linuxtrack-Qt6-Wayland"

MY_PN="linuxtrack-Qt6-Wayland"
SRC_URI="https://github.com/StarTuz/${MY_PN}/archive/v${PV}.tar.gz -> ${PN}-${PV}.tar.gz"
S="${WORKDIR}/${MY_PN}-${PV}"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

# off: our wine has no import libraries for winegcc -shared
IUSE="winebridge"

RDEPEND="
	dev-qt/qtbase:6
	dev-qt/qttools:6[assistant]
	dev-libs/libusb
	dev-libs/mxml:0
	media-libs/liblo
	media-libs/opencv
	sci-libs/onnxruntime
	virtual/opengl
	winebridge? ( virtual/wine )
"
DEPEND="
	${RDEPEND}
	dev-cpp/nlohmann_json
"

src_prepare() {
	# there is no 32-bit libc
	sed -i '/^# liblinuxtrack32/,/^endif/d' src/CMakeLists.txt || die

	cmake_src_prepare
}

src_configure() {
	local mycmakeargs=(
		-DBUILD_WINE_BRIDGE=$(usex winebridge)
	)
	cmake_src_configure
}

src_install() {
	cmake_src_install

	if use winebridge; then
		# Fix rpaths - These three have DT_RUNPATH='-Wl:/usr/lib' otherwise.
		patchelf --set-rpath '$ORIGIN' "${ED}/usr/lib/linuxtrack/NPClient64.dll.so" || die 'Could not fix rpath'
		patchelf --set-rpath '$ORIGIN' "${ED}/usr/lib/linuxtrack/NPClient64UDP.dll.so" || die 'Could not fix rpath'
		patchelf --set-rpath '$ORIGIN' "${ED}/usr/lib/linuxtrack/Tester64.exe.so" || die 'Could not fix rpath'
	fi

	# yoiCore: upstream no longer builds the wii_server that this menu entry starts
	rm "${ED}"/usr/share/applications/linuxtrack-wii.desktop || die

	# Move docs to corret location (CMakeLists.txt hard-codes /usr/share/doc/linuxtrack)
	mv "${ED}/usr/share/doc/linuxtrack" "${ED}/usr/share/doc/${PN}-${PV}"
}

pkg_postinst() {
	xdg_pkg_postinst
	udev_reload
}

pkg_postrm() {
	xdg_pkg_postrm
	udev_reload
}
