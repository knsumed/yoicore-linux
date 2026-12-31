# Copyright 1999-2025 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit multilib-build

DESCRIPTION="Virtual for Message Passing Interface (MPI) v2.0 implementation"

SLOT="0"
KEYWORDS="amd64"
IUSE="cxx fortran romio threads nullmpi"

# yoiCore: our binaries are linked with libmpi.so.40 of Open MPI; those of
# MPICH have another name and another ABI. Open MPI has no abi_x86_* flags.
RDEPEND=">=sys-cluster/openmpi-4.1.2[cxx(-)?,fortran?,romio?,threads(+)?]"
