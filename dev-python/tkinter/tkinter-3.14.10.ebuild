# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

PYTHON_COMPAT=( python3_14 )

inherit python-single-r1 toolchain-funcs

DESCRIPTION="Python's Tk interface and IDLE, for a Python built without them"
HOMEPAGE="https://docs.python.org/3/library/tkinter.html"
SRC_URI="https://www.python.org/ftp/python/${PV}/Python-${PV}.tar.xz"
S="${WORKDIR}/Python-${PV}"

LICENSE="PSF-2"
SLOT="0"
KEYWORDS="amd64"
REQUIRED_USE="${PYTHON_REQUIRED_USE}"

# The base system has dev-lang/python[-tk]: Tk would bring X11 into it.  This
# installs what that flag leaves out, at the same places.
RDEPEND="
	${PYTHON_DEPS}
	!dev-lang/python[tk]
	dev-lang/tcl:=
	dev-lang/tk:=
"
DEPEND="${RDEPEND}"
BDEPEND="virtual/pkgconfig"

src_configure() { :; }

src_compile() {
	local inc=$(python_get_includedir)
	# as Modules/Setup.stdlib.in and configure.ac build it
	set -- $(tc-getCC) ${CPPFLAGS} ${CFLAGS} -fPIC -DWITH_APPINIT=1 \
		-I"${inc}" -I"${inc}/internal" $($(tc-getPKG_CONFIG) --cflags tk tcl) \
		-shared ${LDFLAGS} Modules/_tkinter.c Modules/tkappinit.c \
		-o "_tkinter$("${EPYTHON}" -c 'import sysconfig; print(sysconfig.get_config_var("EXT_SUFFIX"))')" \
		$($(tc-getPKG_CONFIG) --libs tk tcl)
	echo "$@"
	"$@" || die
}

src_install() {
	local lib=$(python_get_stdlib)

	exeinto "${lib#"${EPREFIX}"}/lib-dynload"
	doexe _tkinter.*.so
	insinto "${lib#"${EPREFIX}"}"
	doins -r Lib/tkinter Lib/idlelib
	python_optimize "${ED}${lib#"${EPREFIX}"}"/{tkinter,idlelib}

	python_fix_shebang Tools/scripts/idle3
	newbin Tools/scripts/idle3 "idle${EPYTHON#python}"
	# found by the python-exec wrapper /usr/bin/idle
	dosym -r "/usr/bin/idle${EPYTHON#python}" "/usr/lib/python-exec/${EPYTHON}/idle"
}
