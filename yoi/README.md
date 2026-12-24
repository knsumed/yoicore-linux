# yoi-source

`yoi-source` is what `yoi install --source` and `yoi update --source` run; `yoi`
itself is the Rust program in [`../yoi2`](../yoi2). It never resolves
dependencies itself: every change to the system is made by Portage.

```
yoi-source search QUERY        search package names and descriptions
yoi-source install PACKAGE...  install binary packages (--source: build on this machine)
yoi-source remove PACKAGE...   remove packages nothing depends on (@system is refused)
yoi-source update              sync (signature checked), update @world, clean up
yoi-source setup               detect the CPU and write compiler flags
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
