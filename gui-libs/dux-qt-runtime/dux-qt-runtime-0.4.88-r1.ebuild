# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit cmake toolchain-funcs

GIT_REVISION=f87837a7af6e4307d8e806c6887276d23563dd79
DESCRIPTION="Quickshell as a shared library, for desktop shells with their own program"
HOMEPAGE="https://github.com/duxlabs-dev/dux-qt-runtime"
SRC_URI="https://github.com/duxlabs-dev/dux-qt-runtime/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz"

LICENSE="LGPL-3 GPL-3"
SLOT="0"
KEYWORDS="amd64"

# private Qt headers are used: rebuild with every Qt release, like gui-apps/quickshell
RDEPEND="
	dev-libs/glib:2
	dev-libs/wayland
	dev-qt/qtbase:6=[dbus,vulkan,X]
	dev-qt/qtdeclarative:6=
	dev-qt/qtsvg:6=
	dev-qt/qtwayland:6=
	media-libs/libglvnd
	media-libs/mesa
	media-video/pipewire:=
	net-misc/networkmanager
	net-wireless/bluez
	sys-auth/polkit
	sys-libs/pam
	x11-libs/libdrm
	x11-libs/libxcb:=
	x11-libs/libxkbcommon
"
DEPEND="
	${RDEPEND}
	dev-util/vulkan-headers
"
BDEPEND="
	dev-cpp/cli11
	dev-cpp/cpptrace[unwind]
	dev-libs/wayland-protocols
	dev-qt/qtshadertools:6
	dev-util/spirv-tools
	dev-util/wayland-scanner
	virtual/pkgconfig
"

# Linked whenever the build finds them.
RDEPEND+=" dev-cpp/cpptrace"
DEPEND+=" dev-cpp/cpptrace"

src_configure() {
	# as for gui-apps/quickshell: mold breaks it at run time
	tc-ld-is-mold && tc-ld-force-bfd
	local mycmakeargs=(
		-DDISTRIBUTOR="yoiCore"
		-DGIT_REVISION=${GIT_REVISION}
		-DCRASH_HANDLER=ON
		-DBUILD_TESTING=OFF
	)
	cmake_src_configure
}
