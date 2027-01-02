# Copyright 1999-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

ECM_TEST="true"
KFMIN=6.26.0
QTMIN=6.11.2
inherit ecm plasma.kde.org xdg

DESCRIPTION="Monitor system sensors, process information and other system resources"
HOMEPAGE="https://apps.kde.org/plasma-systemmonitor/"

LICENSE="|| ( GPL-3 GPL-2 )"
SLOT="6"
KEYWORDS="amd64"
IUSE=""

DEPEND="
	>=dev-libs/kirigami-addons-1.1.0:6
	>=dev-qt/qtbase-${QTMIN}:6[dbus,gui,widgets]
	>=dev-qt/qtdeclarative-${QTMIN}:6
	>=kde-frameworks/kconfig-${KFMIN}:6
	>=kde-frameworks/kcoreaddons-${KFMIN}:6
	>=kde-frameworks/kcrash-${KFMIN}:6
	>=kde-frameworks/kdbusaddons-${KFMIN}:6
	>=kde-frameworks/kglobalaccel-${KFMIN}:6
	>=kde-frameworks/ki18n-${KFMIN}:6
	>=kde-frameworks/kiconthemes-${KFMIN}:6
	>=kde-frameworks/kio-${KFMIN}:6
	>=kde-frameworks/kitemmodels-${KFMIN}:6
	>=kde-frameworks/knewstuff-${KFMIN}:6
	>=kde-frameworks/kpackage-${KFMIN}:6
	>=kde-frameworks/kservice-${KFMIN}:6
	>=kde-frameworks/kwindowsystem-${KFMIN}:6
	>=kde-plasma/libksysguard-${KDE_CATV}:6
"
RDEPEND="${DEPEND}
	>=kde-frameworks/kirigami-${KFMIN}:6
	>=kde-frameworks/kitemmodels-${KFMIN}:6
	>=kde-frameworks/kquickcharts-${KFMIN}:6
	>=kde-plasma/ksystemstats-${KDE_CATV}:6
"

PATCHES=( "${FILESDIR}/${P}-old-pages.patch" )

CMAKE_SKIP_TESTS=(
	# bug 977514, problem when running with translations available
	TestPageManager
)

src_prepare() {
	# yoiCore: the list of applications needs the control groups of systemd's
	# user sessions: list the processes on the first page instead.
	sed -i '/pages\/applications.page/d' src/CMakeLists.txt || die
	sed -i 's/overview.page,applications.page,/overview.page,/' src/page/systemmonitor.kcfg || die
	awk '
		FNR == NR { if (/^Title.*=./) titles = titles $0 "\n"; next }
		/^\[/ { face = /^\[Face-108592549200736\]/; done = 0 }
		face && /^Title/ { if (!done++) printf "%s", titles; next }
		{ gsub(/ksysguard\.applicationstable/, "ksysguard.processtable"); print }
	' src/pages/processes.page src/pages/overview.page > overview.page || die
	mv overview.page src/pages/ || die
	grep -q processtable src/pages/overview.page || die

	ecm_src_prepare
}
