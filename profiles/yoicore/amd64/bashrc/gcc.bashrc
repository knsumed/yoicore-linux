# Build this package with GCC and the GNU binutils instead of the LLVM
# toolchain.  Used for packages that cannot be built with Clang (glibc) and
# for the GCC toolchain itself.
export CC="${CHOST}-gcc" CXX="${CHOST}-g++" CPP="${CHOST}-gcc -E"
export LD="${CHOST}-ld" AR="${CHOST}-ar" NM="${CHOST}-nm" RANLIB="${CHOST}-ranlib"
export STRIP="${CHOST}-strip" OBJCOPY="${CHOST}-objcopy" OBJDUMP="${CHOST}-objdump"
export READELF="${CHOST}-readelf"
