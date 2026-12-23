# Copyright 1999-2025 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

USE_RUBY="ruby32 ruby33 ruby34 ruby40"

RUBY_FAKEGEM_DOCDIR="doc"
RUBY_FAKEGEM_EXTRADOC="ChangeLog README.rdoc"

inherit ruby-fakegem

DESCRIPTION="Small RSpec clone weighing less than 350 LoC"
HOMEPAGE="https://leahneukirchen.org/repos/bacon/"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

ruby_add_bdepend "test? ( dev-ruby/rdoc )"
