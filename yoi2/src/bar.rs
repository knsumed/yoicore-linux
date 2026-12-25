// Copyright 2026 yoiCore-linux contributors
// SPDX-License-Identifier: GPL-2.0-only
//! The progress bar, on a terminal only: `installing [---●------]  34/188  name`.

use std::io::{IsTerminal, Write};
use std::sync::{Mutex, OnceLock};
use std::time::{Duration, Instant};

struct Bar {
    drawn: Option<Instant>,
    done: u64,
    total: u64,
}

static BAR: Mutex<Bar> = Mutex::new(Bar { drawn: None, done: 0, total: 0 });

/// The dot of the bar, when there is a terminal to draw it on.
fn dot() -> Option<char> {
    static DOT: OnceLock<Option<char>> = OnceLock::new();
    *DOT.get_or_init(|| match std::env::var("TERM").as_deref() {
        _ if !std::io::stdout().is_terminal() => None,
        Err(_) | Ok("dumb") => None,
        Ok("linux") => Some('•'), // the console's font has no bigger one
        _ => Some('●'),
    })
}

fn columns() -> usize {
    unsafe extern "C" {
        fn ioctl(fd: i32, request: std::ffi::c_ulong, ...) -> i32;
    }
    let mut size = [0u16; 4];
    // SAFETY: TIOCGWINSZ fills a struct winsize, four unsigned shorts.
    match unsafe { ioctl(1, 0x5413, size.as_mut_ptr()) } {
        0 if size[1] > 0 => size[1].into(),
        _ => 80,
    }
}

fn draw(what: &str, done: u64, total: u64, text: &str, dot: char, columns: usize) -> String {
    const WIDTH: u64 = 30;
    let at = (done.min(total) * (WIDTH - 1)).checked_div(total).unwrap_or(0) as usize;
    let rest = WIDTH as usize - 1 - at;
    let line = format!("{what} [{}{dot}{}] {text}", "-".repeat(at), "-".repeat(rest));
    line.chars().take(columns - 1).collect()
}

fn put(bar: &mut Bar, what: &str, text: &str, dot: char) {
    let line = draw(what, bar.done, bar.total, text, dot, columns());
    let mut out = std::io::stdout().lock();
    let _ = write!(out, "\r{line}\x1b[K").and_then(|_| out.flush());
    bar.drawn = Some(Instant::now());
}

/// Package `k` of `n` is next.  False: no terminal, say it another way.
pub fn step(what: &str, k: usize, n: usize, name: &str) -> bool {
    let Some(dot) = dot() else { return false };
    let mut bar = BAR.lock().unwrap();
    (bar.done, bar.total) = (k as u64, n as u64);
    put(&mut bar, what, &format!("{k:>width$}/{n}  {name}", width = n.to_string().len()), dot);
    true
}

/// `total` bytes are to be downloaded.
pub fn bytes(total: u64) {
    let mut bar = BAR.lock().unwrap();
    (bar.done, bar.total) = (0, total);
}

/// `n` more bytes are here.
pub fn add(n: u64) {
    let Some(dot) = dot() else { return };
    let mut bar = BAR.lock().unwrap();
    bar.done = (bar.done + n).min(bar.total); // a second try counts twice
    if bar.total > 0 && bar.drawn.is_none_or(|t| t.elapsed() > Duration::from_millis(50)) {
        let text = {
            let mib = |n: u64| n as f64 / 1048576.0;
            format!("{:.1} / {:.1} MiB", mib(bar.done), mib(bar.total))
        };
        put(&mut bar, "downloading", &text, dot);
    }
}

/// Is there a terminal for the bar?
pub fn shown() -> bool {
    dot().is_some()
}

/// Before anything else is written on the terminal.
pub fn clear() {
    if BAR.lock().unwrap().drawn.take().is_some() {
        let _ = write!(std::io::stdout(), "\r\x1b[K");
    }
}

#[cfg(test)]
mod tests {
    use super::draw;

    #[test]
    fn the_dot_goes_from_left_to_right() {
        let bar = |done, total| draw("x", done, total, "a", '●', 80);
        assert_eq!(bar(0, 10), format!("x [●{}] a", "-".repeat(29)));
        assert_eq!(bar(10, 10), format!("x [{}●] a", "-".repeat(29)));
        assert_eq!(bar(11, 10), bar(10, 10));
        assert_eq!(bar(0, 0), bar(0, 10));
        assert_eq!(draw("x", 1, 2, &"long ".repeat(30), '●', 80).chars().count(), 79);
    }
}
