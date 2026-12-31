// Copyright 2026 yoiCore-linux contributors
// SPDX-License-Identifier: GPL-2.0-only
//! Runs Portage's commands in order on a thread of its own, so that the next
//! packages need not wait for a script (C82).  Portage takes half a second to
//! start: `ebuild_server.py` starts it once and forks for each script.  Where
//! that does not work, each command is started by itself.

use crate::scripts::command;
use std::ffi::OsString;
use std::io::{self, BufRead, BufReader, Write};
use std::os::fd::OwnedFd;
use std::os::unix::ffi::OsStrExt;
use std::os::unix::net::UnixStream;
use std::os::unix::process::ExitStatusExt;
use std::path::{Path, PathBuf};
use std::process::{Child, ExitStatus, Stdio};
use std::sync::mpsc::{channel, Sender};
use std::sync::{Arc, Mutex};

pub struct Job {
    pub program: PathBuf,
    pub args: Vec<OsString>,
    pub env: Vec<(&'static str, OsString)>,
    pub root: PathBuf,
    pub quiet: bool,
}

enum Message {
    /// Whoever waits, or what to note if it fails.
    Run(Job, Result<Sender<io::Result<ExitStatus>>, String>),
    /// A directory that the jobs before it use.
    Remove(PathBuf),
    /// Start Portage: scripts will come.
    Prepare(PathBuf, PathBuf),
    /// Portage or what it runs on is replaced: start it again next time.
    Restart,
    Wait(Sender<()>),
}

#[derive(Default)]
pub struct Runner {
    thread: Mutex<Option<Sender<Message>>>,
    late: Arc<Mutex<Vec<String>>>,
}

impl Runner {
    fn send(&self, m: Message) {
        let mut thread = self.thread.lock().unwrap();
        let tx = thread.get_or_insert_with(|| {
            let (tx, rx) = channel();
            let late = self.late.clone();
            std::thread::spawn(move || {
                let mut server = Server::Off;
                for m in rx {
                    match m {
                        Message::Run(job, Ok(reply)) => drop(reply.send(server.run(&job))),
                        Message::Run(job, Err(what)) => match server.run(&job) {
                            Ok(s) if s.success() => {}
                            Ok(s) => late.lock().unwrap().push(format!("{what} failed ({s})")),
                            Err(e) => late.lock().unwrap().push(format!("{what} not run ({}: {e})", job.program.display())),
                        },
                        Message::Remove(dir) => drop(std::fs::remove_dir_all(dir)),
                        Message::Prepare(ebuild, root) => server.start(&ebuild, &root),
                        Message::Restart => server = Server::Off,
                        Message::Wait(reply) => drop(reply.send(())),
                    }
                }
            });
            tx
        });
        tx.send(m).expect("the thread of the scripts ended");
    }

    /// After every job before it.
    pub fn run(&self, job: Job) -> io::Result<ExitStatus> {
        let (tx, rx) = channel();
        self.send(Message::Run(job, Ok(tx)));
        rx.recv().map_err(io::Error::other)?
    }

    /// Without waiting; `wait` returns `what` if it fails.
    pub fn later(&self, job: Job, what: String) {
        self.send(Message::Run(job, Err(what)));
    }

    pub fn prepare(&self, ebuild: PathBuf, root: PathBuf) {
        self.send(Message::Prepare(ebuild, root));
    }

    pub fn remove(&self, dir: PathBuf) {
        self.send(Message::Remove(dir));
    }

    /// Until every job is done.
    pub fn wait(&self) -> Vec<String> {
        if self.thread.lock().unwrap().is_some() {
            let (tx, rx) = channel();
            self.send(Message::Wait(tx));
            let _ = rx.recv();
        }
        std::mem::take(&mut *self.late.lock().unwrap())
    }

    pub fn restart(&self) {
        if self.thread.lock().unwrap().is_some() {
            self.send(Message::Restart);
        }
    }
}

enum Server {
    Off,
    /// It does not work here.
    Never,
    /// `ready`: it said so.
    On { child: Child, pipe: BufReader<UnixStream>, ebuild: PathBuf, ready: bool },
}

impl Drop for Server {
    fn drop(&mut self) {
        if let Server::On { child, pipe, .. } = self {
            let _ = pipe.get_ref().shutdown(std::net::Shutdown::Both);
            let _ = child.wait();
        }
    }
}

/// python-exec's copy of `program` and its interpreter, if there is only one.
fn python_script(program: &Path) -> Option<(PathBuf, PathBuf)> {
    if !std::fs::canonicalize(program).ok()?.ends_with("python-exec2") {
        return None;
    }
    let dirs = std::fs::read_dir("/usr/lib/python-exec").ok()?.flatten();
    let mut found = dirs.map(|d| d.path().join(program.file_name().unwrap())).filter(|p| p.is_file());
    let script = found.next().filter(|_| found.next().is_none())?;
    let mut line = String::new();
    BufReader::new(std::fs::File::open(&script).ok()?).read_line(&mut line).ok()?;
    Some((script, line.strip_prefix("#!")?.trim().into()))
}

/// Runs the text of ebuild_server.py.
const LOADER: &str = "import os; exec(os.environ.pop('YOI_SERVER'))";

impl Server {
    fn start(&mut self, program: &Path, root: &Path) {
        if matches!(self, Server::Off) && program.ends_with("ebuild") {
            *self = python_script(program).and_then(|(s, python)| Server::spawn(s, &python, root)).unwrap_or(Server::Never);
        }
    }

    fn spawn(script: PathBuf, python: &Path, root: &Path) -> Option<Server> {
        let (ours, theirs) = UnixStream::pair().ok()?;
        let mut cmd = command(python, root);
        // Not as an argument: `ps` would show all of it.
        cmd.args(["-c", LOADER]).arg(&script).env("YOI_SERVER", include_str!("ebuild_server.py")).stdin(Stdio::from(OwnedFd::from(theirs)));
        let child = cmd.spawn().ok()?;
        drop(cmd); // our copy of its end: else its death goes unseen
        Some(Server::On { child, pipe: BufReader::new(ours), ebuild: script, ready: false })
    }

    fn answer(&mut self) -> io::Result<ExitStatus> {
        let Server::On { pipe, .. } = self else { return Err(io::Error::other("not started")) };
        let mut line = String::new();
        pipe.read_line(&mut line)?;
        line.trim().parse().map(ExitStatus::from_raw).map_err(|_| io::Error::other("it ended"))
    }

    fn run(&mut self, job: &Job) -> io::Result<ExitStatus> {
        if !job.quiet {
            crate::bar::clear(); // the script may write on the terminal
        }
        self.start(&job.program, &job.root);
        if matches!(self, Server::On { ready: false, .. }) {
            if self.answer().is_err() {
                *self = Server::Never;
            } else if let Server::On { ready, .. } = self {
                *ready = true;
            }
        }
        if let Server::On { pipe, ebuild, .. } = self {
            let script = ebuild.with_file_name(job.program.file_name().unwrap_or_default());
            let mut line = script.as_os_str().as_bytes().to_vec();
            for a in &job.args {
                line.push(0);
                line.extend(a.as_bytes());
            }
            line.extend([0, 0]);
            for (k, v) in &job.env {
                line.extend([k.as_bytes(), b"=", v.as_bytes(), &[0]].concat());
            }
            if script.is_file() && !line.contains(&b'\n') {
                line.push(b'\n');
                let done = pipe.get_mut().write_all(&line).and_then(|()| self.answer());
                if done.is_err() {
                    *self = Server::Off;
                }
                return done;
            }
        }
        let mut cmd = command(&job.program, &job.root);
        cmd.args(&job.args).envs(job.env.iter().map(|(k, v)| (k, v)));
        if job.quiet {
            cmd.stdout(Stdio::null());
        }
        cmd.status()
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn jobs_run_in_order_and_failures_are_kept() {
        let dir = std::env::temp_dir().join(format!("yoi-runner-{}", std::process::id()));
        let _ = std::fs::remove_dir_all(&dir);
        std::fs::create_dir_all(&dir).unwrap();
        let log = dir.join("log");
        let job = |script: &str| Job {
            program: "/bin/sh".into(),
            args: vec!["-c".into(), format!("{script}; echo {script:?} >> \"$LOG\"").into()],
            env: vec![("LOG", log.clone().into())],
            root: dir.clone(),
            quiet: false,
        };
        let r = Runner::default();
        assert!(r.wait().is_empty());
        r.later(job("sleep 0.2"), "first".into());
        r.later(Job { args: vec!["-c".into(), "exit 3".into()], ..job("") }, "second".into());
        r.restart();
        assert!(r.run(job("true")).unwrap().success());
        assert_eq!(std::fs::read_to_string(&log).unwrap(), "sleep 0.2\ntrue\n");
        assert_eq!(r.wait(), ["second failed (exit status: 3)"]);
        assert!(r.wait().is_empty());
        std::fs::remove_dir_all(&dir).unwrap();
    }

    #[test]
    fn one_portage_runs_many_scripts() {
        let dir = std::env::temp_dir().join(format!("yoi-server-{}", std::process::id()));
        let _ = std::fs::remove_dir_all(&dir);
        let module = dir.join("portage/package/ebuild");
        std::fs::create_dir_all(&module).unwrap();
        // As much of Portage as the server touches.
        let doebuild = "class BinpkgEnvExtractor:\n    _get_saved_env_path = lambda s: s.settings['T'] + '/environment.bz2'\n    \
            _get_dest_env_path = lambda s: s.settings['T'] + '/environment'\n    _async_wait = lambda s: 0\n\
            _post_phase_cmds = {'postinst': 1}\n_spawn_phase = lambda phase, s: open(s['T'] + '/seen', 'a').write(open(s['T'] + '/environment').read())\n";
        std::fs::write(module.join("doebuild.py"), doebuild).unwrap();
        for (file, text) in [
            ("util/locale.py", "split_LC_ALL = check_locale = lambda *a, **k: 0\n"),
            ("dbapi/vartree.py", "class vardbapi: pass\n"),
            ("locks.py", "_get_lock_fn = lambda: 0\n"),
        ] {
            let file = dir.join("portage").join(file);
            std::fs::create_dir_all(file.parent().unwrap()).unwrap();
            std::fs::write(file, text).unwrap();
        }
        let portage = format!(
            "from . import const, locks\nimport portage.dbapi.vartree\nclass Settings(dict):\n    lock = unlock = lambda self: 0\n    backup_changes = lambda self, key: 0\nsettings = Settings(T={dir:?}, EAPI='8')\nconfig = lambda clone: clone\nclass portdb:\n    doebuild_settings = settings\n_reset_legacy_globals = lambda: 0\n"
        );
        std::fs::write(dir.join("portage/__init__.py"), portage).unwrap();
        std::fs::write(dir.join("portage/const.py"), format!("PORTAGE_BIN_PATH = {dir:?}\n")).unwrap();
        std::fs::write(dir.join("isolated-functions.sh"), "").unwrap();
        std::fs::write(dir.join("phase-functions.sh"), "__filter_readonly_variables() { $PORTAGE_PYTHON filter 'ROOT T'; }\n").unwrap();
        let filter = "def filter_bash_environment(bad, i, o):\n    o.writelines(l for l in i if not bad.match(l.split(b'=')[0]))\n";
        std::fs::write(dir.join("filter-bash-environment.py"), filter).unwrap();
        let environment = || std::fs::write(dir.join("environment"), "ROOT=x\nTT=y\n1=z\n").unwrap();
        environment();
        let say = "open(os.environ['LOG'], 'a').write(f'{os.getppid() == START} {sys.argv[1:]} {os.environ.get(\"X\")}\\n')";
        let script = dir.join("ebuild");
        let ebuild = format!(
            "import os, sys\nsys.path.insert(0, {dir:?})\nSTART = os.getpid()\ndef main():\n    {say}\n    import portage\n    d = portage.package.ebuild.doebuild\n    if sys.argv[1] == 'c':\n        e = d.BinpkgEnvExtractor()\n        e.settings = portage.settings\n        e._start()\n    d._spawn_phase('postinst', portage.settings)\n    sys.exit(sys.argv[2] == 'bad')\n"
        );
        std::fs::write(&script, ebuild).unwrap();
        std::fs::write(dir.join("env-update"), "import os, sys\nSTART = os.getppid()\n".to_string() + say).unwrap();
        let log = dir.join("log");
        let mut server = Server::spawn(script, Path::new("python3"), &dir).expect("the server starts");
        let mut run = |program: &str, args: &[&str], x: Option<&str>| {
            let env = [("LOG", log.clone().into())].into_iter().chain(x.map(|x| ("X", x.into()))).collect();
            let args = args.iter().map(OsString::from).collect();
            server.run(&Job { program: program.into(), args, env, root: dir.clone(), quiet: false }).unwrap().code()
        };
        assert_eq!(run("/usr/bin/ebuild", &["a b", "postinst"], Some("1")), Some(0));
        assert_eq!(run("/usr/bin/env-update", &[], None), Some(0));
        assert!(!dir.join("environment").exists(), "left for the next script");
        // The one of the package, packed: `extract`.
        let pack = "import bz2, sys; open(sys.argv[1], 'wb').write(bz2.compress(b'ROOT=x\\nTZ=y\\n1=z\\n'))";
        assert!(std::process::Command::new("python3").args(["-c", pack]).arg(dir.join("environment.bz2")).status().unwrap().success());
        assert_eq!(run("/usr/bin/ebuild", &["c", "bad"], None), Some(1));
        let expect = "True ['a b', 'postinst'] 1\nTrue [] None\nTrue ['c', 'bad'] None\n";
        assert_eq!(std::fs::read_to_string(&log).unwrap(), expect);
        assert_eq!(std::fs::read_to_string(dir.join("seen")).unwrap(), "TT=y\nTZ=y\n");
        // yoi ended before the server was ready.
        let (ours, theirs) = UnixStream::pair().unwrap();
        drop(ours);
        let mut orphan = std::process::Command::new("python3");
        orphan.args(["-c", LOADER]).arg(dir.join("ebuild")).env("YOI_SERVER", include_str!("ebuild_server.py")).env("LOG", &log);
        let out = orphan.stdin(Stdio::from(OwnedFd::from(theirs))).output().unwrap();
        assert_eq!(String::from_utf8_lossy(&out.stderr), "");
        std::fs::remove_dir_all(&dir).unwrap();
    }
}
