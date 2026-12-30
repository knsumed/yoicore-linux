# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit ghc-package

DESCRIPTION="xmonad with a panel and a place for the icons of programs"
HOMEPAGE="https://github.com/knsumed/yoicore-linux"
S="${WORKDIR}"

LICENSE="GPL-2"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	>=dev-lang/ghc-9.0.2:=
	x11-wm/xmonad:=
	x11-wm/xmonad-contrib:=
"
RDEPEND="
	${DEPEND}
	media-video/wireplumber
	x11-misc/trayer-srg
	x11-misc/xmobar
"

src_compile() {
	# Compiled here: at the login of the user it would take long and could fail.
	cp "${FILESDIR}"/xmonad.hs . || die
	"$(ghc-getghc)" --make xmonad.hs -o xmonad || die
}

src_install() {
	# x11-misc/xsession-dbus starts it as the session xmonad
	exeinto /usr/libexec/xmonad-yoicore
	doexe xmonad
	insinto /etc/xdg/xmonad
	doins "${FILESDIR}"/xmonad.hs
	insinto /etc/xdg/xmobar
	doins "${FILESDIR}"/xmobarrc
}
