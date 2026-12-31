# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit ukui

DESCRIPTION="Settings, log and helper libraries of the UKUI desktop"

LICENSE="Apache-2.0 CC0-1.0 MIT LGPL-3+"

DEPEND="
	dev-cpp/yaml-cpp:=
	dev-db/sqlite:3
	dev-libs/glib:2
	dev-libs/openssl:=
	dev-qt/qtbase:6[sql,sqlite]
	sys-apps/dbus
	sys-auth/elogind
	x11-libs/gtk+:3
"
RDEPEND="
	${DEPEND}
	dev-lang/python
	dev-python/dbus-python
	dev-python/pygobject
	dev-python/pyyaml
	dev-python/tkinter
	dev-python/watchdog
"
BDEPEND+="
	dev-cpp/nlohmann_json
"

src_prepare() {
	# the bundled copy of nlohmann_json is too old for Clang
	rm -r src/diagnostics/nlohmann || die
	ukui_src_prepare
}

src_install() {
	ukui_src_install
	dosym ../share/kysdk/kysdk-base/kconf2-editor /usr/bin/kconf2-editor
	fperms +x /usr/share/kysdk/kysdk-base/{conf2-session.py,conf2-system.py,kconf2-editor}
	ukui_dbus_service com.kylin.kysdk.conf2 /usr/share/kysdk/kysdk-base/conf2-system.py
	ukui_dbus_service com.kylin.kysdk.SyncConfig /usr/bin/conf2-sync-system
}
