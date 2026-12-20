// Copyright 2026 yoiCore-linux contributors
// SPDX-License-Identifier: GPL-2.0-only
//! Writes a synthetic binhost index of N packages (default 15808, the size
//! of Arch's official repositories) for yoi's benchmarks:
//! `cargo run --release --example synth_index -- OUT.Packages [N]`.

use std::fmt::Write;

fn main() {
    let mut args = std::env::args().skip(1);
    let out = args.next().expect("output file");
    let n: usize = args.next().map(|a| a.parse().unwrap()).unwrap_or(15808);
    let cats = ["app-misc", "dev-libs", "dev-python", "media-libs", "net-misc", "sys-apps", "x11-libs", "kde-frameworks"];
    let mut s = String::from("ARCH: amd64\nREPO: yoicore\nVERSION: 0\n\n");
    let mut seed: u64 = 42;
    let mut rnd = |m: usize| {
        seed = seed.wrapping_mul(6364136223846793005).wrapping_add(1442695040888963407);
        ((seed >> 33) as usize) % m
    };
    for i in 0..n {
        let cat = cats[i % cats.len()];
        let mut deps = String::new();
        // Each package depends on up to 12 packages listed before it.
        for _ in 0..rnd(13).min(i) {
            let j = rnd(i);
            let _ = write!(deps, ">={}/pkg{j}-1.0 ", cats[j % cats.len()]);
        }
        let _ = write!(
            s,
            "BUILD_ID: 1\nCPV: {cat}/pkg{i}-1.{}.{}\nDESC: Synthetic package number {i} for benchmarks\n\
             IUSE: doc +ssl test\nLICENSE: GPL-2\nPATH: {cat}__pkg{i}-1.{}.{}-1.gpkg.tar\n\
             RDEPEND: {}\nSHA512: {:0128x}\nSIZE: {}\nSLOT: 0\nUSE: amd64 ssl\n\n",
            i % 7, i % 13, i % 7, i % 13, deps.trim_end(), i, 10000 + rnd(5_000_000)
        );
    }
    std::fs::write(&out, s).unwrap();
}
