# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_USE_PEP517=setuptools
PYTHON_COMPAT=( python3_14 )

inherit distutils-r1 pypi

DESCRIPTION="Check Ansible playbooks for practices that could be improved"
HOMEPAGE="https://github.com/ansible/ansible-lint"

LICENSE="GPL-3+"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	>=app-admin/ansible-core-2.16.19
	>=dev-python/ansible-compat-26.3.0[${PYTHON_USEDEP}]
	>=dev-python/black-25.2.0[${PYTHON_USEDEP}]
	>=dev-python/cffi-1.15.1[${PYTHON_USEDEP}]
	>=dev-python/cryptography-46.0.7[${PYTHON_USEDEP}]
	>=dev-python/distro-1.9.0[${PYTHON_USEDEP}]
	>=dev-python/filelock-3.20.3[${PYTHON_USEDEP}]
	>=dev-python/jsonschema-4.10.0[${PYTHON_USEDEP}]
	>=dev-python/packaging-22.0[${PYTHON_USEDEP}]
	>=dev-python/pathspec-1.0.3[${PYTHON_USEDEP}]
	>=dev-python/pyyaml-6.0.1[${PYTHON_USEDEP}]
	>=dev-python/referencing-0.36.2[${PYTHON_USEDEP}]
	>=dev-python/ruamel-yaml-0.18.11[${PYTHON_USEDEP}]
	>=dev-python/subprocess-tee-0.4.1[${PYTHON_USEDEP}]
	>=dev-python/wcmatch-8.5.0[${PYTHON_USEDEP}]
	>=dev-util/yamllint-1.38.0
"
BDEPEND="
	>=dev-python/setuptools-scm-7.0.5[${PYTHON_USEDEP}]
"
