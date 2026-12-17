# Asset Preloader API

`backend.FunkEngine.assets` exposes a `PreloadQueue` and `AssetPreloader`.

```haxe
FunkEngine.assets.enqueue(
	"stage:school",
	system.assets.PreloadQueue.PreloadPriority.STAGE,
	() -> true,
	() -> false,
	() -> loadSchoolStage()
);
```

Requests have stable priority ordering, reject duplicate pending/active IDs, can be cancelled while queued, and report queued/loading/loaded/cached/failed/cancelled status. `processNext()` executes one request synchronously; callers should use it only when that work is appropriate for the current thread. The game loading integration uses `takeNext()` and `execute()` to dispatch existing work through `LoadingState`'s worker pool.

Priority constants, from highest to lowest: `REQUIRED_GAMEPLAY`, `CHARACTER`, `STAGE`, `AUDIO`, `OPTIONAL_EFFECT`, and `NONESSENTIAL`. The existing loader determines validation and cache availability; the queue does not fabricate background loading support.
