# Copyright 1999-2025 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DIST_AUTHOR=SREZIC
DIST_VERSION=2.015
inherit perl-module virtualx

DESCRIPTION="lite JPEG loader for Tk::Photo"

SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	media-libs/libjpeg-turbo:=
	>=dev-perl/Tk-800.15.0
"
BDEPEND="
	${RDEPEND}
	>=virtual/perl-ExtUtils-MakeMaker-6.580.0
	dev-perl/Devel-CheckLib
"

PATCHES=(
	"${FILESDIR}/${P}-Modernize-C.patch"
)

src_prepare() {
	perl-module_src_prepare
	# The patch above corrects only the prototype.
	perl -0pi -e 's/^StringWriteJPEG\(interp, dataPtr, format, blockPtr\)\n.*?\n\{/StringWriteJPEG(Tcl_Interp *interp, Tcl_Obj *format, Tk_PhotoImageBlock *blockPtr)\n{/ms;
		s/(result;\n)    Tcl_DString data;/$1    Tcl_DString data, *dataPtr = &data;/;
		s/ImgFixStringWriteProc\(.*?\);/Tcl_DStringInit(dataPtr);/' imgJPEG.c || die
	! grep -q ImgFixStringWriteProc imgJPEG.c || die
}

src_test() {
	virtx perl-module_src_test
}
