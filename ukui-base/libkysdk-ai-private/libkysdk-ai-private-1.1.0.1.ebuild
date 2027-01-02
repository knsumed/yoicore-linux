# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit ukui

DESCRIPTION="Client library of the Kylin AI services"

LICENSE="GPL-3+"

DEPEND="
	dev-libs/glib:2
	ukui-base/libkylin-ai-system-private
"
RDEPEND="${DEPEND}"
BDEPEND+="
	dev-cpp/nlohmann_json
"

src_prepare() {
	# only the client that ukui-search uses: the assistant service is not packaged
	sed -i '/^add_subdirectory(ai-/d' CMakeLists.txt || die
	ukui_src_prepare
}
