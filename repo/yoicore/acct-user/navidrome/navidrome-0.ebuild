# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit acct-user

DESCRIPTION="User for media-sound/navidrome-bin"
ACCT_USER_HOME=/var/lib/navidrome
ACCT_USER_ID=569
ACCT_USER_GROUPS=( navidrome )

acct-user_add_deps
