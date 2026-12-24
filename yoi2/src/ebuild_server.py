# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
"""Portage started once for many install scripts: runner.rs starts it.

Usage: python -c THIS EBUILD, with a socket as standard input.  A request is
one line, SCRIPT NUL ARGS... NUL NUL KEY=VALUE..., and the answer its wait
status.  Each request runs in a fork, so it starts from a clean Portage.
"""
import os
import runpy
import sys

ebuild = sys.argv[1]
main = runpy.run_path(ebuild, run_name="yoi")["main"]
import portage.package.ebuild.doebuild as doebuild

# Portage's checks after a script.  They are for the build machine: yoi does
# without them for the many packages whose usual scripts it runs itself (C79).
doebuild._post_phase_cmds.pop("preinst", None)
doebuild._post_phase_cmds.pop("postinst", None)


def spawn_phase(phase, settings, *args, spawn=doebuild._spawn_phase, **kwargs):
    if phase == "preinst":  # yoi writes the package's own environment.bz2 after it
        settings.pop("PORTAGE_UPDATE_ENV", None)
    return spawn(phase, settings, *args, **kwargs)


doebuild._spawn_phase = spawn_phase

requests = os.fdopen(os.dup(0), "rb")
answers = os.dup(0)
os.dup2(os.open(os.devnull, os.O_RDONLY), 0)
os.write(answers, b"0\n")
for line in requests:
    args, _, env = line[:-1].partition(b"\0\0")
    args = [os.fsdecode(a) for a in args.split(b"\0")]
    pid = os.fork()
    if not pid:
        requests.close()
        os.close(answers)
        for item in filter(None, env.split(b"\0")):
            key, _, value = item.partition(b"=")
            os.environb[key] = value
        sys.argv = args
        if args[0] == ebuild:
            main()
        else:
            os.dup2(os.open(os.devnull, os.O_WRONLY), 1)
            runpy.run_path(args[0], run_name="__main__")
        sys.exit()
    os.write(answers, b"%d\n" % os.waitpid(pid, 0)[1])
