# Funk Engine 0.51 Compatibility

## Preserved contracts

- Existing game entry point and initial state remain `Main` and `TitleState`.
- Existing `Paths` path resolution, public cleanup methods, asset identifiers, mod precedence, and loader entry points remain available.
- Existing `modsList.txt`, song/chart/character/stage data, Lua/HScript APIs, and save names are not renamed.
- Existing save stores continue to use their current names (`funkin`, `controls_v3`, and `trinity_vs_7a`).
- No additional Haxelib dependency is introduced.
- Desktop-only build-process functionality is isolated from mobile/web gameplay targets.

## Version and configuration

`Project.xml` now reports app version `0.51`. `backend.FunkVersion` supplies the infrastructure version and release name. `backend.FunkConfig` supplies bounded diagnostics/build retention defaults; its settings are runtime defaults and do not rewrite existing user preferences.

## Platform coverage

The existing project target conditionals are retained. The standalone build station uses `sys.io.Process` and threaded native execution and is intended for Windows desktop. Its process supervisor is not available on targets without `sys.thread` support.

## Validation and known limitations

The focused Haxe test harness covers resource ownership, preload priority/deduplication/cancellation, failure diagnostics, sanitized reports, build-history recovery/retention, and real process output/exit/cancellation. Run it from the repository root with:

```text
haxe -cp source -cp tests -D funk_engine_tests -lib openfl -lib lime -main FunkEngineTests --interp
```

Native Windows compilation and interactive game startup require the configured Lime/Haxe/C++ toolchain and must be run separately. Cancellation of the `haxelib` process tree and GPU allocation estimates require target-platform validation.
