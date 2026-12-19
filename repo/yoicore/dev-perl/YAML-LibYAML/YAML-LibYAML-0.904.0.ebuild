# Copyright 1999-2025 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DIST_AUTHOR=TINITA
DIST_VERSION=v${PV}
inherit perl-module

DESCRIPTION="Perl YAML Serialization using XS and libyaml"

SLOT="0"
KEYWORDS="amd64"

PERL_RM_FILES=("t/author-pod-syntax.t")
