# Copyright 1999-2024 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit desktop java-pkg-2

PDOC=VLT-PRO-ESO-19000-1932-V4

DESCRIPTION="ESO astronomical data file organizer"
HOMEPAGE="https://www.eso.org/sci/software/gasgano.html"
SRC_URI="ftp://ftp.eso.org/pub/dfs/${PN}/${P}.tar.gz
	doc? ( https://www.eso.org/sci/software/gasgano/${PDOC}.pdf )"

LICENSE="Apache-1.1"
SLOT="0"
KEYWORDS="amd64"
IUSE="doc"

DEPEND=">=virtual/jdk-1.8:*"
RDEPEND="
	>=virtual/jre-11:*
	dev-java/gnu-regexp:1
	dev-java/jal:0
	dev-java/junit:0
"
BDEPEND="app-arch/unzip"

src_prepare() {
	java-pkg-2_src_prepare
	sed -i \
		-e "s:^BASE=\`pwd\`:BASE=${EPREFIX}/usr/share/${PN}:" \
		-e 's:$BASE/share/:$BASE/lib/:g' \
		bin/gasgano || die

	# yoiCore: it looks for its icons with the class loader of Java itself, which since Java 9
	# only searches the module java.base; it did not start without them there
	unzip -q share/gasgano.jar 'org/eso/gasgano/gui/icons/*' -d icons || die
	sed -i \
		-e 's:^eval $JRE $optjre :eval $JRE --patch-module java.base=$BASE/icons --add-opens java.base/org.eso.gasgano.gui.icons=ALL-UNNAMED $optjre :' \
		bin/gasgano || die
	grep -q patch-module bin/gasgano || die
	# yoiCore: its default settings name the rules as gasgano/config/VLT.oca
	sed -i 's:^cd $currentdir$:cd $BASE/..:' bin/gasgano || die
}

src_install() {
	dobin bin/*
	java-pkg_dojar share/*.jar
	insinto /usr/share/${PN}
	doins -r config icons
	make_desktop_entry gasgano "Gasgano FITS Organizer"
	use doc && newdoc "${DISTDIR}"/${PDOC}.pdf user-manual.pdf
}
