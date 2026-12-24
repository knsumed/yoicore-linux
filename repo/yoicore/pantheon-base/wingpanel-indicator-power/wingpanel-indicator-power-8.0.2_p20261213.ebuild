# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

PANTHEON_REPO="panel-power"
# GTK 4 version, not tagged yet.
PANTHEON_COMMIT="a05fccab01492de8e3f938c92fe9c76e1ebea14c"

inherit pantheon

DESCRIPTION="Power indicator for Wingpanel"

LICENSE="GPL-3"
KEYWORDS="amd64"

DEPEND="
	>=dev-libs/granite-7.8
	gnome-base/libgtop:2=
	gui-libs/gtk:4
	pantheon-base/wingpanel
	virtual/libudev:=
"
RDEPEND="
	${DEPEND}
	sys-power/upower
"
