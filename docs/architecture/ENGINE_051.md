# Funk Engine 0.51 Architecture

## Runtime coordination

`backend.FunkEngine` initializes and owns the diagnostics, memory tracker, and asset-preload coordinator. `Main` initializes it after the existing game and save setup, and registers shutdown with Lime's application exit signal. The public `Paths`, game-state, scripting, and save APIs remain the compatibility boundary.

The coordinator deliberately does not own gameplay state or replace HaxeFlixel's caches. `backend.Paths` registers resource observations, and `MusicBeatState` releases its ownership marker during destruction. Existing cache cleanup remains responsible for actual graphics and sound release.

## Assets and threading

`states.LoadingState` remains the asset-discovery and loading implementation. Its prepared items are deduplicated and ordered by `system.assets.PreloadQueue`; the existing `FixedThreadPool`, `preloadGraphic`, and `preloadSound` perform the actual work. Required song audio is scheduled before character and stage images, and optional priority levels are available to callers. OpenFL/Flixel graphics work remains on existing loading paths; no general claim of asynchronous OpenFL loading is made.

## Diagnostics

Diagnostics carry a unique ID, severity, category, message, timestamp, subsystem, optional path and resolution, and repeat count. The in-memory history is bounded. TXT and JSON reports are written under `logs/`; report history and build logs have configurable retention/caps. Diagnostic output redacts common credential-like key/value patterns and URL user-info.

Reports contain observed diagnostics; they do not claim a subsystem is healthy merely because no failure was recorded.

## Build tool and public installer

`buildtool/Project.xml` defines a separate Haxe/OpenFL Windows application. Its entry point now displays the public Funk Engine release catalog; `installer.ReleaseCatalog` accepts only stable semantic-version tags with the expected source asset, a GitHub release URL belonging to the configured public repository, and GitHub's SHA-256 asset digest. No token or developer credential is embedded.

`buildtool/installer.nsi` packages the Haxe application and its required `lime.ndll` into a single-file launcher. The public workflow builds this launcher and a source archive from tracked files. Stable publication additionally requires a stable `vMAJOR.MINOR.PATCH` tag and the repository variable `FUNK_ENGINE_INSTALLER_READY=true`.

The existing `system.build.BuildManager`, `BuildHistory`, and `BuildWindow` remain in the source tree as build-monitor functionality; they are not currently the installer pipeline. `VS7A-BuildSystem/` and `ProtectionSystem/` are excluded from public source archives and ignored by Git to keep developer-only components out of public releases.

**Current implementation limit:** the Haxe UI can query and validate release metadata, but it does not yet download the source, provision a private Haxe/MSVC environment, compile Funk Engine, install/update/uninstall the game, create shortcuts, or roll back an installation. The EXE produced by CI is therefore a catalog/bootstrap prototype, not a finished public installer.

History is persisted to `logs/build-history.json`; per-build output is under `logs/builds/`. Records and logs are bounded by `FunkConfig`.

## Lifecycle

1. `Main` finishes existing platform, mod, preference, and save initialization.
2. `FunkEngine.initialize()` constructs infrastructure services and records configuration validation.
3. Asset requests flow through existing engine loaders, with queue state and cache ownership observed.
4. Lime's `onExit` signal writes reports and shuts down the coordinator. Crash handling attempts report output before process exit.

## Known limitations

- Available system memory is not portable across OpenFL targets; `availableSystemBytes` is reported as unknown. Runtime allocation and tracked estimates are reported separately.
- Estimated resource bytes are cache bookkeeping estimates, not measured GPU allocations.
- Priority categories are limited by metadata in the existing preload lists; unclassified images are scheduled as stage assets.
- Build cancellation targets the supervised Haxe/Lime process handle. Platform process-tree behavior depends on the Haxelib/Lime launcher and should be validated on the target Windows toolchain.
- Build artifact verification for Windows expects `export/release/windows/bin/FunkEngine.exe`, matching the current `Project.xml` app file.
