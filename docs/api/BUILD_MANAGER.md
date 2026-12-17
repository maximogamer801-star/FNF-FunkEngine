# Build Manager API

The standalone OpenFL build station creates a `system.build.BuildManager` with the repository root. It runs in its own application, not the game runtime.

```haxe
var manager = new BuildManager(projectRoot);
manager.start("windows");
for (event in manager.pollEvents())
	trace(event.type, event.text);
```

The default command is `haxelib run lime build <target> -release`. The manager captures stdout and stderr, counts observed warning/error lines, records start/end/duration/exit status, persists bounded output/history, and verifies the expected Windows executable only after a zero exit code. Use `cancel()` for an asynchronous request or `cancelAndWait()` during application shutdown. Cancellation addresses only the managed process handle.

`BuildHistory.all(?target, ?status)` filters persistent results, and `exportJson(destination)` exports the current history. Corrupt history is preserved as a `.corrupt` recovery file and reported to the caller.

Progress percentages are intentionally not exposed: only observed process events and verified artifacts are reported.
