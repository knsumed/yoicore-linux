# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit ecm

DESCRIPTION="Inspect your application accessibility tree"
HOMEPAGE="https://apps.kde.org/accessibilityinspector"
SRC_URI="
	https://download.kde.org/stable/release-service/${PV}/src/accessibility-inspector-${PV}.tar.xz
"

LICENSE="GPL-2+ LGPL-2+"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	dev-qt/qtbase:6[gui,widgets]
	kde-frameworks/kconfigwidgets:6
	kde-frameworks/kcoreaddons:6
	kde-frameworks/kcrash:6
	kde-frameworks/kdbusaddons:6
	kde-frameworks/ki18n:6
	kde-frameworks/kxmlgui:6
	media-libs/libqaccessibilityclient:6
"
RDEPEND="${DEPEND}"
BDEPEND="
	virtual/pkgconfig
"
