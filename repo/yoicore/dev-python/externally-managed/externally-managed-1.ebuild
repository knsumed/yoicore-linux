# Copyright 2023-2025 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="The note that keeps pip out of the Python of the system"
HOMEPAGE="https://peps.python.org/pep-0668/"
S=${WORKDIR}

LICENSE="GPL-2"
SLOT="0"
KEYWORDS="amd64"
RDEPEND="!dev-python/gentoo-common"

src_install() {
	insinto /usr/lib/python
	# https://peps.python.org/pep-0668/
	newins - EXTERNALLY-MANAGED <<-EOF
		[externally-managed]
		Error=
		 The system-wide Python of yoiCore should be maintained
		 using the system package manager (yoi).

		 If the package in question is not packaged for yoiCore, please
		 consider installing it inside a virtual environment, e.g.:

		   python -m venv /path/to/venv
		   . /path/to/venv/bin/activate
		   pip install mypackage

		 To exit the virtual environment, run:

		   deactivate

		 The virtual environment is not deleted, and can be re-entered by
		 re-sourcing the activate file.
	EOF
}
