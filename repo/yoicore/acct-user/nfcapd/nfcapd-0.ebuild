# Copyright 2027 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit acct-user

DESCRIPTION="User for net-analyzer/nfdump (nfcapd)"
ACCT_USER_ID=-1
ACCT_USER_GROUPS=( nfcapd )

acct-user_add_deps
