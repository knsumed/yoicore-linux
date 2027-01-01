# Copyright 1999-2025 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

# yoiCore: our only Python is 3.14
PYTHON_COMPAT=( python3_{13..14} )
DISTUTILS_USE_PEP517=setuptools
inherit desktop distutils-r1 xdg-utils

DESCRIPTION="nwg-shell configuration utility"
HOMEPAGE="https://github.com/nwg-piotr/nwg-shell-config"
SRC_URI="https://github.com/nwg-piotr/nwg-shell-config/archive/v${PV}.tar.gz -> ${P}.tar.gz"
LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	dev-libs/libayatana-appindicator
	dev-python/i3ipc[${PYTHON_USEDEP}]
	dev-python/psutil[${PYTHON_USEDEP}]
	dev-python/pygobject:3[${PYTHON_USEDEP}]
	dev-python/requests[${PYTHON_USEDEP}]
	gui-libs/gtk-layer-shell[introspection]
	gui-apps/nwg-shell
	sci-geosciences/geopy[${PYTHON_USEDEP}]
	x11-libs/gtk+:3
"
DEPEND="${RDEPEND}"

src_prepare() {
	# libappindicator is dead, this one has the same interface
	sed -e "s/'AppIndicator3', '0.1'/'AyatanaAppIndicator3', '0.1'/" \
		-e "s/import AppIndicator3$/import AyatanaAppIndicator3 as AppIndicator3/" \
		-i nwg_shell_config/{screenshot_applet,update_indicator}.py || die
	# yoiCore: it crashed for a user who never ran nwg-shell-installer
	sed -e "s/^\( *\)save_json(shell_data, shell_data_file)/\1os.makedirs(get_shell_data_dir(), exist_ok=True)\n&/" \
		-i nwg_shell_config/tools.py || die
	# yoiCore: there is no systemctl
	sed -i 's/systemctl \(-i \)\?\(suspend\|hibernate\|poweroff\|reboot\)/loginctl \1\2/' \
		nwg_shell_config/{locker,main_sway,main_hyprland,ui_components}.py nwg_shell_config/shell/* || die
	distutils-r1_src_prepare
}

python_install_all() {
	distutils-r1_python_install_all
	domenu nwg-shell-config.desktop
	doicon nwg-shell-config.svg
	doicon nwg-shell-update.svg
	doicon nwg-shell-translate.svg
	doicon nwg-update-noupdate.svg
	doicon nwg-update-available.svg
	doicon nwg-update-checking.svg
}

pkg_postinst() {
	xdg_desktop_database_update
}

pkg_postrm() {
	xdg_desktop_database_update
}
