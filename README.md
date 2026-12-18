<p align="center">
  <img src="branding/yoi-logo.png" alt="yoi logo" width="320">
</p>

# yoiCore-linux

yoiCore-linux is a source-based Linux distribution, currently a
**personal prototype**:

- seeded from **Linux From Scratch**;
- managed by **Portage** with Gentoo-compatible ebuilds;
- driven by its own package manager front-end, **`yoi`**.

It is not affiliated with Gentoo or with the Linux From Scratch project. Its
lineage from both is documented in the [architecture](docs/architecture.md).

## Status

Design phase. Nothing here is usable yet.

| Area | State |
|---|---|
| Architecture | draft: [`docs/architecture.md`](docs/architecture.md) |
| Roadmap | draft: [`docs/roadmap.md`](docs/roadmap.md) |
| LFS bootstrap | not started |
| `yoi` | not started |
| Installer | not started |

## Key choices

- **Base system:** glibc, OpenRC, x86_64 only. Clang is the default
  compiler; GCC is kept where it is required.
- **Packages:** EAPI 8 ebuilds and global USE flags identical to Gentoo's,
  with one version per package. Binary packages are GPKG, signed with GPG.
- **`yoi`:** `yoi install`, `yoi remove`, `yoi update` and `yoi search`.
  It is a thin front-end; Portage does the dependency resolution.

## License

The distribution's own code (scripts, tools, configuration) is licensed
under the [GNU GPL, version 2](LICENSE). Packages keep their upstream
licenses.
