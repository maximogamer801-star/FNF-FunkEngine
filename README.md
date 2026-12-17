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

If you wish to disable things like *FunkCode Scripts* or *Video Cutscenes*, you can refer to the `Project.xml` file.

Inside `Project.xml`, you will find several variables to customize Funk Engine to your liking.

To start you off, disabling *Video Cutscenes* should be simple, simply delete the line `"VIDEOS_ALLOWED"` or comment it out by wrapping the line in XML-like comments, like this: `<!-- YOUR_LINE_HERE -->`

The Lua compatibility runtime can be disabled by commenting out or deleting the line with `LUA_ALLOWED`. Other FunkCode and customization options are available in `Project.xml`.

## FunkCode softcoding

FunkCode is the unified scripting namespace of Funk Engine. It replaces the old `psychlua` namespace while preserving Lua compatibility.

Currently available:
* Lua scripts (`.lua`) with the desktop Lua runtime.
* HScript/Haxe scripts (`.hx`) with the desktop HScript runtime.

Planned FunkCode language adapters:
* JavaScript, TypeScript, Python, Ruby, PHP, Perl, Java, Kotlin, C#, C, C++, Rust, Go, Swift, Dart, Zig, R, Julia, Scala, Groovy, Elixir, Erlang, Lisp, Clojure, Tcl, Racket, Scheme, V, Odin, Nim, Crystal, D, F#, Haxe, and Lua.

Refer to [the build and scripting documentation](docs/BUILDING.md) for the supported toolchain and compatibility details.

## Language support

Funk Engine automatically reads translation files from mods and `assets/translations/shared/data`. Any translation with a valid `<language>-<region>.lang` file can be selected in the Language menu.

The repository currently includes:
* `en-US` — English (United States), the default language.
* `pt-BR` — Portuguese (Brazil).

The localization system also supports regional variants such as:
* English: `en-US`, `en-GB`, `en-CA`, `en-AU`, `en-NZ`, `en-ZA`, `en-IN`, `en-IE`.
* Spanish: `es-ES`, `es-MX`, `es-AR`, `es-CL`, `es-CO`, `es-PE`, `es-US`, `es-UY`, `es-VE`.
* Portuguese: `pt-BR`, `pt-PT`, `pt-AO`, `pt-MZ`, `pt-CV`.
* French: `fr-FR`, `fr-CA`, `fr-BE`, `fr-CH`, `fr-LU`.
* German: `de-DE`, `de-AT`, `de-CH`, `de-LU`.
* Italian: `it-IT`, `it-CH`.
* Chinese: `zh-CN`, `zh-TW`, `zh-HK`, `zh-SG`, `zh-MY`.
* Arabic: `ar-SA`, `ar-EG`, `ar-AE`, `ar-MA`, `ar-DZ`, `ar-TN`, `ar-IQ`, `ar-JO`.
* Additional locales: `nl-NL`, `nl-BE`, `pl-PL`, `ru-RU`, `uk-UA`, `be-BY`, `cs-CZ`, `sk-SK`, `sl-SI`, `hr-HR`, `sr-RS`, `bs-BA`, `ro-RO`, `hu-HU`, `bg-BG`, `el-GR`, `tr-TR`, `he-IL`, `fa-IR`, `hi-IN`, `bn-BD`, `bn-IN`, `ta-IN`, `te-IN`, `mr-IN`, `gu-IN`, `pa-IN`, `kn-IN`, `ml-IN`, `ur-PK`, `th-TH`, `vi-VN`, `id-ID`, `ms-MY`, `fil-PH`, `ja-JP`, `ko-KR`, `sv-SE`, `da-DK`, `no-NO`, `nb-NO`, `nn-NO`, `fi-FI`, `is-IS`, `et-EE`, `lv-LV`, `lt-LT`, `sw-KE`, `sw-TZ`, `af-ZA`, `zu-ZA`, `xh-ZA`, `ga-IE`, `cy-GB`, `gd-GB`, `eu-ES`, `ca-ES`, `gl-ES`, `mt-MT`, `hy-AM`, `ka-GE`, `az-AZ`, `kk-KZ`, `ky-KG`, `uz-UZ`, `mn-MN`, `km-KH`, `lo-LA`, `my-MM`, `ne-NP`, `si-LK`.

Additional language and regional variants can be added as `.lang` files; they are discovered dynamically by the Language menu.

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
* Existing paths, mods, gameplay states, Lua/HScript entry points, save names, asset identifiers, and the FunkCode namespace remain compatible.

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
* Existing gameplay, charts, songs, character/stage data, mod directories, Lua/HScript scripts, FunkCode namespace, translations, and save stores are preserved.
* Desktop build tooling is isolated from mobile and web gameplay targets.
* Focused Haxe infrastructure tests cover resource ownership, preload priority and cancellation, diagnostics, report sanitization, and build-history behavior.

> The public build station is currently a release-catalog prototype. It does not yet download and compile the engine, provision a Haxe/MSVC environment, install or update the game, create shortcuts, or provide rollback.

#### Funk Engine, based on Friday Night Funkin'
