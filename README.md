## Funk Engine 0.51 — Infrastructure Update

Funk Engine is an integrated Haxe game engine built on HaxeFlixel, OpenFL, and Lime. Version 0.51 adds coordinated diagnostics, conservative resource tracking, a priority-aware bridge to the existing loader, and a standalone Haxe build monitor. Existing gameplay, mods, scripts, and save identifiers remain in place.

- [Architecture and lifecycle](docs/architecture/ENGINE_051.md)
- [Installer architecture and status](docs/architecture/INSTALLER.md)
- [Compatibility notes](docs/compatibility/COMPATIBILITY_051.md)
- [Build and test commands](docs/BUILDING.md)
- [Changelog](CHANGELOG.md)

The standalone build station is a separate OpenFL desktop application and does not run inside the game. It supervises the repository's Windows release command and records observed process output and exit status.

---

## Installation:

Refer to [the Build Instructions](/docs/BUILDING.md)

## Customization:

If you wish to disable things like *Lua Scripts* or *Video Cutscenes*, you can refer to the `Project.xml` file.

Inside `Project.xml`, you will find several variables to customize Funk Engine to your liking.

To start you off, disabling *Video Cutscenes* should be simple, simply delete the line `"VIDEOS_ALLOWED"` or comment it out by wrapping the line in XML-like comments, like this: `<!-- YOUR_LINE_HERE -->`

Same goes for *Lua Scripts*, comment out or delete the line with `LUA_ALLOWED`, this and other customization options are all available within the `Project.xml` file.

## Softcoding (.lua/.hx)

Refer to [the build and scripting documentation](docs/BUILDING.md) for information about Lua and HScript support in Funk Engine.

## Credits:
* Funk Engine - Integrated Haxe/HaxeFlixel game engine.
* Friday Night Funkin' - Original game by ninjamuffin99, PhantomArcade, evilsk8r, and Kawai Sprite.

***

# Features

## Funk Engine 0.51 infrastructure

### Runtime coordination
* Central lifecycle coordinator for engine configuration, diagnostics, memory tracking, and asset preload coordination.
* Runtime version and configuration APIs through `FunkEngine`, `FunkVersion`, and `FunkConfig`.
* Coordinated startup and shutdown behavior integrated with the existing Lime application lifecycle.
* Existing paths, mods, gameplay states, Lua/HScript entry points, save names, and asset identifiers remain compatible.

### Asset preloading
* Priority-aware preload queue for existing loading states.
* Deduplicated, ordered asset scheduling while retaining the current worker pool and loaders.
* Required song audio is queued before character and stage assets.
* Optional priority levels are available without replacing the existing `Paths` API.

### Memory and resource tracking
* Ownership-aware tracking for loaded graphics and sounds.
* Cache and runtime memory statistics through the existing resource infrastructure.
* Resource ownership markers are released when gameplay states are destroyed.
* Existing cache cleanup behavior remains responsible for actual asset release.

### Diagnostics and reports
* Structured diagnostics with unique IDs, severity, category, timestamps, subsystem, paths, resolution, and repeat counts.
* Severity filtering and duplicate-suppression support.
* Bounded in-memory diagnostic history.
* TXT and JSON reports under `logs/`, with credential-like value redaction.
* Crash and normal shutdown paths attempt to preserve diagnostic reports.

### Haxe build station
* Separate Haxe/OpenFL desktop build application that does not run inside the game.
* Native Haxe/Lime process supervision with output capture and exit status.
* Cancellation, bounded build history and logs, persistent records, and artifact verification.
* Windows release monitoring for `export/release/windows/bin/FunkEngine.exe`.

### Public release catalog
* The standalone build tool can query public releases from `maximogamer801-star/FNF-FunkEngine`.
* Stable semantic-version releases are validated against the required `FunkEngine-source.zip` asset and SHA-256 digest.
* Drafts, prereleases, unsupported tags, mismatched URLs, and unverified assets are rejected.
* No API token or developer credential is embedded in the application.

### Compatibility and testing
* Existing gameplay, charts, songs, character/stage data, mod directories, Lua/HScript scripts, and save stores are preserved.
* Desktop build tooling is isolated from mobile and web gameplay targets.
* Focused Haxe infrastructure tests cover resource ownership, preload priority and cancellation, diagnostics, report sanitization, and build-history behavior.

> The public build station is currently a release-catalog prototype. It does not yet download and compile the engine, provision a Haxe/MSVC environment, install or update the game, create shortcuts, or provide rollback.

#### Funk Engine, based on Friday Night Funkin'
