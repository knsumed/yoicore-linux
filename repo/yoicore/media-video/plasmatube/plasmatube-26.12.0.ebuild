# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

KDE_ORG_CATEGORY="multimedia"
ECM_TEST="false"
KFMIN=6.27.0
QTMIN=6.11.2
inherit ecm gear.kde.org xdg

DESCRIPTION="YouTube, Invidious and PeerTube video player"
HOMEPAGE="https://apps.kde.org/plasmatube/"

LICENSE="|| ( GPL-2 GPL-3 ) GPL-3+ LGPL-2+ CC0-1.0 CC-BY-SA-4.0"
SLOT="6"
KEYWORDS="amd64"

DEPEND="
	>=dev-qt/qtbase-${QTMIN}:6[concurrent,dbus,gui,widgets]
	>=dev-qt/qtdeclarative-${QTMIN}:6
	>=dev-qt/qtsvg-${QTMIN}:6
	>=kde-frameworks/kconfig-${KFMIN}:6
	>=kde-frameworks/kcoreaddons-${KFMIN}:6
	>=kde-frameworks/kdbusaddons-${KFMIN}:6
	>=kde-frameworks/ki18n-${KFMIN}:6
	>=kde-frameworks/kirigami-${KFMIN}:6
	>=kde-frameworks/kwindowsystem-${KFMIN}:6
	dev-libs/kirigami-addons:6
	dev-libs/qtkeychain:=[qt6(+)]
	media-libs/mpvqt:=
"
RDEPEND="
	${DEPEND}
	>=kde-frameworks/kdeclarative-${KFMIN}:6
	>=kde-frameworks/kitemmodels-${KFMIN}:6
	>=kde-frameworks/purpose-${KFMIN}:6
	net-misc/yt-dlp
"
