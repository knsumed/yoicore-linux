# Copyright 1999-2025 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DIST_AUTHOR=SBECK
DIST_VERSION=1.12
DIST_EXAMPLES=("examples/*")
inherit perl-module

DESCRIPTION="Framework for more readable interactive test scripts"

SLOT="0"
KEYWORDS="amd64"

BDEPEND=">=virtual/perl-ExtUtils-MakeMaker-6.300.0"

src_test() {
	perl_rm_files t/pod_coverage.t t/pod.t t/_pod_coverage.t t/_pod.t
	perl-module_src_test
}
