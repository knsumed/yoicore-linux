# Copyright 1999-2025 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

SLOT="0"
DESCRIPTION="FSF Emacs compatibility files"
XEMACS_PKG_CAT="standard"

KEYWORDS="amd64"

inherit xemacs-packages

RDEPEND="app-xemacs/xemacs-base
"
