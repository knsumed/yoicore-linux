# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

UKUI_ORIG=tar.xz
UKUI_BUILD=qmake
inherit ukui

# the protocol files of the compositor are the same ones under the MIT licence
_WLCOM="kylin-wayland-compositor_1.3.2.orig.tar.xz"

DESCRIPTION="Widget and window libraries of the UKUI desktop"
SRC_URI+="
	mirror://debian/pool/main/k/kylin-wayland-compositor/${_WLCOM}
	https://snapshot.debian.org/archive/debian/20261223T000000Z/pool/main/k/kylin-wayland-compositor/${_WLCOM}
"

LICENSE="BSD GPL-3+ LGPL-3+ MIT"

DEPEND="
	dev-cpp/waylandpp:=
	dev-libs/gsettings-qt
	dev-libs/openssl:=
	dev-libs/wayland
	dev-qt/qt5compat:6
	dev-qt/qtbase:6=[concurrent,dbus,gui,network,sql,wayland,widgets,X,xml]
	dev-qt/qtsvg:6
	dev-qt/qtwayland:6
	kde-frameworks/kiconthemes:6
	kde-frameworks/kwindowsystem:6[wayland,X]
	kde-plasma/kwayland:6
	media-libs/giflib:=
	sys-auth/elogind
	ukui-base/libkysdk-base
	x11-libs/libX11
"
RDEPEND="${DEPEND}"
BDEPEND+="
	dev-util/wayland-scanner
"

PATCHES=(
	"${FILESDIR}"/${P}-old-protocols.patch
)

src_prepare() {
	local xml
	for xml in ukui-{blur-v1,startup-v2,window-management} kywc-capture-v1; do
		cp "${WORKDIR}"/kylin-wayland-compositor-*/protocols/${xml}.xml kysdk-waylandhelper/protocols/ || die
	done
	rm kysdk-waylandhelper/protocols/ukui-{shell,startup-v1}.xml || die
	sed -i "s/-lstb//" kysdk-kabase/kabase/kabase.pro || die # not used
	# the Qt plugin "ukui-shell", which reads the property "no title bar", is not
	# published: windows with their own title bar got a second one
	sed -i -e 's/widget->setProperty("ukui_surface_no_titlebar", true)/(new UkuiWindowHelper(widget))->removeTitleBar()/' \
		-e '/#include "ukuistylehelper.h"/a #include "kysdk-ukuiwindowhelper/ukuiwindowhelper.h"' \
		kysdk-waylandhelper/src/ukuistylehelper/ukuistylehelper.cpp || die
	# that class is in a library of its own, which must come first
	sed -i -e '/kysdk-waylandhelper \\$/d' -e '/kysdk-ukuiwindowhelper \\$/a\    kysdk-waylandhelper \\' kysdk-application.pro || die
	echo 'LIBS += -Lsrc/kysdk-ukuiwindowhelper -lkysdk-ukuiwindowhelper' \
		>> kysdk-waylandhelper/kysdk-waylandhelper.pro || die
	sed -i 's/^    d->m_ukuiWindowHelper = new UkuiWindowHelper(this);/&\n    d->m_ukuiWindowHelper->removeTitleBar();/' \
		kysdk-qtwidgets/src/kwidget.cpp || die
	sed -i -e 's/^    setObjectName("Kdialog");/&\n    (new UkuiWindowHelper(this))->removeTitleBar();/' \
		-e '/ukui-decoration-manager.h/a #include "kysdk-ukuiwindowhelper/ukuiwindowhelper.h"' \
		kysdk-qtwidgets/src/kdialog.cpp || die
	ukui_src_prepare
}

src_configure() {
	# "debug" installs a git hook
	local myqmakeargs=( CONFIG-=debug CONFIG+=release )
	ukui_src_configure
}
