# Copyright 1999-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit toolchain-funcs

DESCRIPTION="Tiling window manager based on binary space partitioning"
HOMEPAGE="https://github.com/baskerville/bspwm/"
SRC_URI="https://github.com/baskerville/bspwm/archive/${PV}.tar.gz -> ${P}.tar.gz"

LICENSE="BSD-2"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	x11-libs/libxcb:=
	x11-libs/xcb-util
	x11-libs/xcb-util-keysyms
	x11-libs/xcb-util-wm
"
RDEPEND="${DEPEND}
	x11-misc/dex
	x11-misc/sxhkd
"

src_compile() {
	emake CC="$(tc-getCC)"
}

src_install() {
	emake DESTDIR="${D}" PREFIX="${EPREFIX}/usr" DOCPREFIX="${EPREFIX}/usr/share/doc/${PF}" install

	exeinto /etc/X11/Sessions
	newexe "${FILESDIR}"/${PN}-session ${PN}

	insinto /usr/share/xsessions
	doins contrib/freedesktop/bspwm.desktop
	# yoiCore: bspwm alone has no keys, no panel and no sound
	sed -i -e 's|^Exec=.*|Exec=/etc/X11/Sessions/bspwm|' \
		"${ED}"/usr/share/xsessions/bspwm.desktop || die
	exeinto /etc/xdg/bspwm
	doexe examples/bspwmrc
	cat >> "${ED}"/etc/xdg/bspwm/bspwmrc <<-'EOF' || die

		# polybar shows the volume only if sound runs before it: wait up to 10 seconds
		command -v polybar > /dev/null && ! pgrep -x polybar > /dev/null && {
			for i in 1 2 3 4 5 6 7 8 9 10; do
				[ -S "$XDG_RUNTIME_DIR/pulse/native" ] && break
				sleep 1
			done
			exec polybar
		} &
	EOF

	insinto /etc/xdg/sxhkd
	doins examples/sxhkdrc

	dodoc -r examples
	docompress -x /usr/share/doc/${PF}/examples
}
