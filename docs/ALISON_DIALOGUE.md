# Alison Dialogue

Alison Dialogue is an optional dialogue layer for the existing HaxeFlixel project. It does not replace `cutscenes.DialogueBox` or `cutscenes.DialogueBoxPsych`; scripted and AI providers both feed the same dialogue manager and UI.

## Demo

In the 3D school map, press **V** to open Alison's sample conversation. **Enter/Space** completes or advances text, **Up/Down** selects a choice, **P** pauses, and **Esc** returns to the map. The sample starts in JRPG presentation, switches to Visual Novel for a branch, and runs an allow-listed demo event. That event is also sent to the map's existing notification component; dialogue text is passed to the existing `SpeechBridge` when a voice backend is configured, while captions remain available without one.

The gallery, music-player, and computer screens now open the same `alison_intro` substate instead of depending on the unavailable `MaigoSpeaker` class. Their non-dialogue gallery/media assets and underlying controls remain; the interaction controls are gated while Alison's substate is active, and the existing seen-dialogue flags are only recorded after a completed conversation.

Those screens are packaged as HScript text assets under `assets/shared/scripts/states/` and hosted by the native `GalleryState`, `states.gallery.ComputerState`, and `states.gallery.MusicPlayerState` states through their shared `GalleryScriptState` lifecycle. The gallery menu item uses the native credits state on targets without HScript.

No Alison portrait art is bundled or synthesized. Character portraits and scene backgrounds are optional asset paths supplied by the game's character data and dialogue JSON.

## Modules

- `source/vs7a/dialogue/data`: validated conversations, lines, choices, events, and character profiles.
- `source/vs7a/dialogue/core`: conversation state, bounded context/memory, persistence interface, and allow-listed event handlers.
- `source/vs7a/dialogue/ai`: provider contract, scripted fallback, AI parser, and configurable transport connector.
- `source/vs7a/dialogue/ui` and `audio`: shared JRPG/Visual Novel rendering, optional portrait assets, and optional typing sounds.
- `source/states/AlisonDialogueSubState.hx`: playable sample, hosted over the current map.

The optional AI transport is injected through `AIConnector.transport`; it receives the endpoint, runtime-supplied API key, model, bounded prompt, and timeout. The connector also enforces that timeout and reports transport exceptions. Context-construction, request, timeout, and response-validation failures use the scripted fallback. No endpoint, credential, or network dependency is hard-coded. Use `AIDialogueProvider` with `ScriptedDialogueProvider` as its offline fallback. AI-produced events are rejected unless their ids are registered by the game. The bounded prompt includes the configured/current character id, location, recent lines, world facts, and limited memory categories.

Memory categories are current-conversation context, session memory, event memory, character memory, and player preferences. Persistence is opt-in through `IDialogueMemoryStore`; the demonstration uses a separate `FlxSave` binding.

## Conversation JSON

Place files under `assets/shared/data/vs7a/` and load them by id. `alison_intro.json` demonstrates the supported shape:

- top-level `id`, `presentation` (`jrpg` or `visual-novel`) and `lines`;
- line `speaker`, `text`, optional expression, typing speed/sound, portrait/background asset, events, choices, and next-line index; Visual Novel lines may also provide a `characters` array with character id, expression, optional portrait path, and `left`/`center`/`right` position to show multiple characters;
- each choice has display text, a next-line index, and optional allow-listed events.

The parser rejects missing or oversized content, unsupported presentation modes, invalid jump targets, and malformed events with readable errors.

## Build validation

The project is configured through `Project.xml` and builds using the existing HaxeFlixel toolchain described in `BUILDING.md`. A `neko` build is not a valid project target here: `LUA_ALLOWED` imports `linc_luajit`, which requires the C++ target. Use the project's configured native desktop target to validate changes.
