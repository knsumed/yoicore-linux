// Copyright 2026 yoiCore-linux contributors
// SPDX-License-Identifier: GPL-2.0-only
//! yoi 2: a binary package manager for yoiCore-linux (architecture C50).

pub mod atom;
pub mod bar;
pub mod fetch;
pub mod gpkg;
pub mod index;
pub mod kernels;
pub mod lists;
pub mod merge;
pub mod moves;
pub mod resolve;
pub mod runner;
pub mod scripts;
pub mod sets;
pub mod snapshot;
pub mod vdb;
pub mod verify;
pub mod version;
pub mod world;

/// `println!` that does not stop the program when nobody reads any more
/// (`yoi update | head`): an install must go on to its end.
#[macro_export]
macro_rules! say {
    ($($a:tt)*) => {{
        use std::io::Write;
        $crate::bar::clear();
        let _ = writeln!(std::io::stdout(), $($a)*);
    }};
}
