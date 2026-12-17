# Changelog

## Funk Engine 0.51 — Infrastructure Update

- Added the `FunkEngine` lifecycle coordinator and centralized 0.51 version/configuration access.
- Added ownership-aware resource tracking and measurable cache/runtime memory statistics. Existing `Paths` memory APIs remain available.
- Routed the existing `LoadingState` preload tasks through a stable, deduplicating priority queue while retaining its current worker pool and resource loaders.
- Added structured diagnostics, severity filtering, duplicate suppression, TXT/JSON reports, and credential-like value redaction.
- Added a standalone Haxe/OpenFL build station and Haxe/Lime process supervision with output capture, cancellation, exit codes, artifact checks, persistent history, and bounded logs.
- Added focused Haxe infrastructure tests and architecture/API/compatibility documentation.

### Compatibility

- Existing songs, charts, asset identifiers, mod directories, Lua/HScript entry points, save names, and gameplay states are not renamed by this update.
- Build progress is not estimated; the monitor reports process events and verifies artifacts from the filesystem.

### Validation status

- Focused Haxe infrastructure tests: run with `haxe -cp source -cp tests -D funk_engine_tests -lib openfl -lib lime -main FunkEngineTests --interp`.
- Native Windows game/build-station compilation and interactive game startup must be verified on a machine with the required Windows C++ toolchain.
