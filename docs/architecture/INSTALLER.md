# Funk Engine Installer architecture and status

## Public release destination

The installer reads releases from `maximogamer801-star/FNF-FunkEngine` through the unauthenticated GitHub REST API. It requires no token. A stable release is usable only if it includes `FunkEngine-source.zip` and GitHub returns a `sha256:<64 hex characters>` asset digest for it. Drafts, prereleases, unsupported tags, mismatched download URLs, and assets without a digest are rejected.

The repository currently has no published releases, so the UI reports that no installable version is available until the first release assets are published.

## Current components

- `buildtool/source/BuildToolMain.hx` initializes the independent Haxe/OpenFL desktop application.
- `buildtool/source/ui/installer/InstallerWindow.hx` presents the dark release-catalog UI and performs the GitHub request on a worker thread.
- `buildtool/source/installer/ReleaseCatalogClient.hx` fetches public release metadata over HTTPS without credentials.
- `buildtool/source/installer/ReleaseCatalog.hx` validates stable tags, source asset identity, the repository-bound HTTPS URL, and SHA-256 digest metadata.
- `buildtool/installer.nsi` wraps the Haxe application and `lime.ndll` in a single-file Windows launcher.
- `.github/workflows/installer.yml` tests the catalog, builds the Windows application, produces the launcher and source archive, and has a gated stable-release publishing job.

The existing `system.build.BuildManager` and `BuildHistory` code is retained, but is not yet connected to a source installation pipeline. The NSIS wrapper only extracts the Haxe UI into its temporary plugin directory, runs it, and exits; it does not install the game.

## Public/private boundary

The workflow builds source archives from the tagged Git commit with `git archive`, never from the working directory. `VS7A-BuildSystem/`, `ProtectionSystem/`, and their launch/setup scripts are ignored by Git and are not part of this public installer. No GitHub token is embedded in the application. The stable publishing job requires a stable `vMAJOR.MINOR.PATCH` tag and the repository Actions variable `FUNK_ENGINE_INSTALLER_READY=true`; leave that variable unset until the complete install/update/uninstall flow and Windows test matrix have passed.

## Toolchain and packaging

The Haxe UI uses Haxe 4.3.7, Lime 8.1.2, and OpenFL 9.3.3 in CI. The single-file launcher contains the compiled Haxe application and Lime native runtime. NSIS is used only as a self-extracting wrapper; installation and compilation logic remains intended to be implemented in Haxe.

## Work still required before public installation

The current executable is not a finished installer. It cannot yet download/verify/extract source, provision isolated Haxe/Haxelib packages, obtain and validate the native MSVC toolchain, run a local game build, validate and stage its output, install/update/uninstall, create shortcuts, or roll back. It also does not yet show download/build progress, cancellation/retry, or retain user configuration.

The full dependency-license inventory, installation/uninstallation guide, and required clean-install/upgrade/failure-recovery tests remain outstanding. Do not enable the stable-release gate or describe the prototype as production-ready until these items are implemented and executed on Windows 10/11.
