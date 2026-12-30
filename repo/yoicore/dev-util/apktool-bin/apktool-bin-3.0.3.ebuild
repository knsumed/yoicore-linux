# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit java-utils-2

DESCRIPTION="Take Android applications apart and build them again"
HOMEPAGE="https://apktool.org/"
SRC_URI="https://github.com/iBotPeaches/Apktool/releases/download/v${PV}/apktool_${PV}.jar"
S="${WORKDIR}"

LICENSE="Apache-2.0"
SLOT="0"
KEYWORDS="amd64"

RDEPEND=">=virtual/jre-1.8:*"

src_unpack() { :; }

src_compile() { :; }

src_install() {
	java-pkg_newjar "${DISTDIR}/apktool_${PV}.jar" apktool.jar
	java-pkg_dolauncher apktool --jar apktool.jar --java_args "-Xmx1024M -Dfile.encoding=utf-8"
}
