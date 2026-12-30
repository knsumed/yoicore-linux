# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="Passphrase window of GnuPG for GNOME and the GTK desktops"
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
	app-crypt/gcr:4=
	dev-libs/glib:2
"
RDEPEND="${DEPEND}
	app-crypt/pinentry[-gtk]
	gnome-base/gnome-keyring
"
BDEPEND="
	sys-devel/gettext
	virtual/pkgconfig
"
IDEPEND=">=app-eselect/eselect-pinentry-0.7.4"

src_configure() {
	local args=(
		--enable-pinentry-gnome3
		# Without a screen (SSH, console) it asks in the terminal.
		--enable-fallback-curses
		--disable-libsecret
		--disable-pinentry-{curses,efl,emacs,fltk,gtk2,qt4,qt5,tqt,tty,qt}
		ac_cv_path_GPGRT_CONFIG="${ESYSROOT}/usr/bin/${CHOST}-gpgrt-config"
	)
	econf "${args[@]}"
}

# The rest is in app-crypt/pinentry.
src_install() {
	emake -C gnome3 DESTDIR="${D}" install
}

pkg_postinst() {
	# app-crypt/pinentry came first and chose its text window, which programs
	# without a terminal cannot use. Only once: later the choice is the user's.
	[[ -z ${REPLACING_VERSIONS} ]] || return 0
	case $(readlink "${EROOT}/usr/bin/pinentry") in
		"" | pinentry-curses | pinentry-tty) eselect pinentry set pinentry-gnome3 ;;
	esac
}

pkg_postrm() {
	eselect pinentry update ifunset
}
