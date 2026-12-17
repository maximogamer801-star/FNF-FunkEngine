# Memory Manager API

`backend.FunkEngine.memory` exposes the `system.memory.MemoryManager` created during engine initialization.

```haxe
FunkEngine.memory.trackAsset("image:ui/menu", "image", "menu-state", 1280 * 720 * 4);
FunkEngine.memory.acquire("image:ui/menu", "gameplay-state");
var unused = FunkEngine.memory.release("image:ui/menu", "menu-state");
var stats = FunkEngine.memory.statistics();
```

`ResourceTracker` tracks resource IDs, kind, estimated bytes, owners, and duplicate ownership requests. `canUnload(id)` is true only after all owners release the resource. `unload(id, callback)` invokes the callback only when that guard passes and removes tracking only when the callback reports success.

The manager does not force garbage collection. Runtime bytes come from OpenFL's `System.totalMemory`; OS-available memory is unknown where no portable API exists. Existing `Paths.clearStoredMemory`, `clearUnusedMemory`, and `freeGraphicsFromMemory` remain supported and retain their state/cache safeguards.
