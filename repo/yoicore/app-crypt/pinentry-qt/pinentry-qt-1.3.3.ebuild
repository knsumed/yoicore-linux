# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit flag-o-matic qt-utils

DESCRIPTION="Passphrase window of GnuPG for KDE Plasma and other Qt desktops"
HOMEPAGE="https://gnupg.org/related_software/pinentry/"
SRC_URI="mirror://gnupg/pinentry/pinentry-${PV}.tar.bz2"
S="${WORKDIR}/pinentry-${PV}"

LICENSE="GPL-2"
SLOT="0"
KEYWORDS="amd64"

# yoiCore: a package of its own, so that gnupg does not bring a desktop's
# libraries to a console system.
DEPEND="
	>=dev-libs/libassuan-2.1:=
	>=dev-libs/libgpg-error-1.17
	sys-libs/ncurses:=
	dev-qt/qtbase:6[gui,widgets]
	kde-frameworks/kguiaddons:6
	kde-frameworks/kwindowsystem:6
	x11-libs/libX11
"
RDEPEND="${DEPEND}
	app-crypt/pinentry[-qt6]
"
BDEPEND="
	sys-devel/gettext
	virtual/pkgconfig
"
IDEPEND=">=app-eselect/eselect-pinentry-0.7.4"

src_configure() {
	# With GCC 16, configure chooses C++11, but Qt 6 needs C++17.
	append-cxxflags -std=gnu++17
	export PATH="${BROOT}$(qt_get_bindir 6):${PATH}"
	export MOC="$(qt_get_broot_binary 6 moc)"

	local args=(
		--enable-pinentry-qt
		# Without a screen (SSH, console) it asks in the terminal.
		--enable-fallback-curses
		--disable-libsecret
		--disable-pinentry-{curses,efl,emacs,fltk,gtk2,qt4,qt5,tqt,tty,gnome3}
		ac_cv_path_GPGRT_CONFIG="${ESYSROOT}/usr/bin/${CHOST}-gpgrt-config"
	)
	econf "${args[@]}"
}

# The rest is in app-crypt/pinentry.
src_install() {
	emake -C qt DESTDIR="${D}" install
	# The name that eselect-pinentry knows.
	dosym pinentry-qt /usr/bin/pinentry-qt6
}

pkg_postinst() {
	# app-crypt/pinentry came first and chose its text window, which programs
	# without a terminal cannot use. Only once: later the choice is the user's.
	[[ -z ${REPLACING_VERSIONS} ]] || return 0
	case $(readlink "${EROOT}/usr/bin/pinentry") in
		"" | pinentry-curses | pinentry-tty) eselect pinentry set pinentry-qt6 ;;
	esac
}

pkg_postrm() {
	eselect pinentry update ifunset
}
