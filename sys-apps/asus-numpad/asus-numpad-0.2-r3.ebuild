# Copyright 1999-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

if [[ ${PV} == "9999" ]] ; then
	EGIT_REPO_URI="https://github.com/xytovl/asus-numpad.git"
	inherit git-r3
else
	SRC_URI="https://github.com/xytovl/${PN}/archive/v${PV}.tar.gz -> ${P}.tar.gz"
	KEYWORDS="amd64"
fi

inherit linux-info meson udev

DESCRIPTION="User-space driver for Asus numpad"
HOMEPAGE="https://github.com/xytovl/asus-numpad"

LICENSE="GPL-3"
SLOT="0"

DEPEND=">=dev-libs/libevdev-1.12.0"
RDEPEND="${DEPEND}
	virtual/udev
"
BDEPEND="virtual/pkgconfig"

CONFIG_CHECK="~I2C_CHARDEV"

src_install() {
	meson_src_install
	# yoiCore: there is no systemd to start asus-numpad@.service
	cat > "${ED}/$(get_udevdir)"/rules.d/99-asus-numpad.rules <<-'EOF' || die
	ACTION=="add", SUBSYSTEM=="input", KERNEL=="event*", ATTRS{name}=="ELAN*Touchpad", RUN+="/sbin/start-stop-daemon --start --background --make-pidfile --pidfile /run/asus-numpad-%k.pid --exec /usr/bin/asus_numpad -- $env{DEVNAME}"
	EOF
}

pkg_postinst() {
	udev_reload
}

pkg_postrm() {
	udev_reload
}
