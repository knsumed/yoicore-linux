# yoi

`yoi` is the package manager front-end of yoiCore-linux. It never resolves
dependencies itself: every change to the system is made by Portage.

```
yoi search QUERY        search package names and descriptions
yoi install PACKAGE...  install binary packages (--source: build on this machine)
yoi remove PACKAGE...   remove packages nothing depends on (@system is refused)
yoi update              sync (signature checked), update @world, clean up
yoi setup               detect the CPU and write compiler flags
```

Common options: `--yes`, `--pretend`, `--dry-run`, `--quiet`;
`install` and `update` also accept `--source`; without it nothing is compiled.

See `docs/architecture.md` (§10) for the design and `docs/test-plan.md`
for the tests.

## Development

```sh
cd yoi
python3 -m pytest                    # unit tests, no Portage needed
PORTAGE_SRC=~/src/portage python3 -m pytest tests/test_portage_integration.py
```
