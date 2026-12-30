#!/bin/bash
# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
# One small extension in C or C++ for each installed language, with the compiler
# that the language remembers.  Run it as root inside a yoiCore system (a
# container is enough) without Clang, with GCC and make.
# Usage: c-extensions.sh [go|python|node|ruby|perl|r|ocaml|ghc]...
# shellcheck disable=SC2016,SC2317  # programs in other languages; called as "lang_$l"
set -u
command -v clang >/dev/null && { echo "remove Clang first: it hides the fault" >&2; exit 2; }
W=$(mktemp -d) || exit 2
trap 'rm -rf "$W"' EXIT
export HOME=$W

lang_go() {
	cat >m.go <<-'X'
		package main

		// static int answer(void) { return 42; }
		import "C"
		import "net/http"

		func main() { _ = http.StatusOK; println(C.answer()) }
	X
	go mod init m && go build -o m . && ./m 2>&1 | grep -qx 42
}

lang_python() {
	cat >m.c <<-'X'
		#include <Python.h>
		static struct PyModuleDef d = {PyModuleDef_HEAD_INIT, "m", NULL, -1, NULL};
		PyMODINIT_FUNC PyInit_m(void) { return PyModule_Create(&d); }
	X
	# The commands that setuptools makes of these values.
	python3 -c 'import subprocess as s, sysconfig as c
v = c.get_config_vars()
s.check_call(f"{v["CC"]} {v["CFLAGS"]} {v["CCSHARED"]} -I{c.get_path("include")} -c m.c -o m.o", shell=True)
s.check_call(f"{v["LDSHARED"]} m.o -o m{v["EXT_SUFFIX"]}", shell=True)
s.check_call(f"{v["AR"]} {v["ARFLAGS"]} m.a m.o", shell=True)' && python3 -c 'import m'
}

lang_node() {
	echo '{"targets": [{"target_name": "m", "sources": ["m.cc"]}]}' >binding.gyp
	echo '{"name": "m", "version": "1.0.0"}' >package.json
	cat >m.cc <<-'X'
		#include <node_api.h>
		static napi_value init(napi_env e, napi_value x) { napi_create_int32(e, 42, &x); return x; }
		NAPI_MODULE(m, init)
	X
	node /usr/lib/node_modules/npm/node_modules/node-gyp/bin/node-gyp.js rebuild --nodedir=/usr &&
		node -p 'require("./build/Release/m.node")' | grep -qx 42
}

lang_ruby() {
	echo '#include <ruby.h>
void Init_m(void) { rb_define_global_const("ANSWER", INT2FIX(42)); }' >m.c
	echo '#include <ruby.h>
class X {};' >n.cpp
	echo 'require "mkmf"; have_header("stdio.h") or abort; create_makefile("m")' >extconf.rb
	ruby extconf.rb && make && ruby -I. -e 'require "m"; exit ANSWER == 42'
}

lang_perl() {
	cat >M.xs <<-'X'
		#include "EXTERN.h"
		#include "perl.h"
		#include "XSUB.h"
		MODULE = M PACKAGE = M
		int
		answer()
		CODE:
			RETVAL = 42;
		OUTPUT:
			RETVAL
	X
	echo 'package M;
our $VERSION = "1";
require XSLoader; XSLoader::load("M", $VERSION); 1;' >M.pm
	echo 'use ExtUtils::MakeMaker; WriteMakefile(NAME => "M", VERSION_FROM => "M.pm");' >Makefile.PL
	perl Makefile.PL && make && perl -Mblib -MM -e 'exit(M::answer() != 42)'
}

lang_r() {
	echo 'void answer(int *x) { *x = 42; }' >m.c
	echo 'extern "C" void other(int *x) { *x = 43; }' >n.cpp
	R CMD SHLIB -o m.so m.c n.cpp &&
		Rscript -e 'dyn.load("m.so"); stopifnot(.C("answer", 0L)[[1]] == 42L)'
}

lang_ocaml() {
	echo '#include <caml/mlvalues.h>
value answer(value u) { return Val_int(42); }' >s.c
	echo 'external answer : unit -> int = "answer" let () = exit (if answer () = 42 then 0 else 1)' >m.ml
	ocamlopt s.c m.ml -o m && ./m && ocamlc -custom s.c m.ml -o b && ./b && ocamlmklib -o s s.o
}

lang_ghc() {
	echo 'int answer(void) { return 42; }' >s.c
	echo '{-# LANGUAGE CPP #-}
#define ANSWER 42
foreign import ccall "answer" answer :: IO Int
main :: IO ()
main = answer >>= \x -> if x == ANSWER then pure () else error "wrong"' >m.hs
	echo '#include <errno.h>
main :: IO ()
main = print (#{const EINTR} :: Int)' >h.hsc
	ghc -O m.hs s.c -o m && ./m && ghc -dynamic -fforce-recomp m.hs s.c -o d && ./d &&
		hsc2hs h.hsc && ghc h.hs -o h && ./h | grep -qx 4
}

[ $# -gt 0 ] || set -- go python node ruby perl r ocaml ghc
failed=0
for l; do
	case $l in python) c=python3 ;; r) c=R ;; *) c=$l ;; esac
	command -v "$c" >/dev/null || { echo "$l: not installed"; continue; }
	mkdir "$W/$l" && cd "$W/$l" || exit 2
	if "lang_$l" >log 2>&1; then echo "$l: ok"; else echo "$l: FAILED"; tail -n 15 log; failed=1; fi
done
exit $failed
