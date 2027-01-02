# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="WeeChat plugin for Slack"
HOMEPAGE="https://github.com/wee-slack/wee-slack"
SRC_URI="https://github.com/wee-slack/wee-slack/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	dev-python/websocket-client
	net-irc/weechat[python]
"

src_install() {
	insinto /usr/share/weechat/python
	doins wee_slack.py
	insinto /usr/share/weechat
	doins weemoji.json
	einstalldocs
}
