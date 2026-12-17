import system.assets.AssetPreloader;
import system.assets.PreloadQueue;
import system.assets.PreloadQueue.PreloadPriority;
import system.assets.PreloadQueue.PreloadStatus;
import system.errors.Diagnostic;
import system.errors.Diagnostic.DiagnosticSeverity;
import system.errors.DiagnosticManager;
import system.errors.ErrorLogger;
import system.build.BuildHistory;
import system.build.BuildManager;
import system.build.BuildManager.BuildEvent;
import system.build.BuildResult;
import system.build.BuildResult.BuildStatus;
import system.memory.MemoryManager;
import system.memory.ResourceTracker;
import sys.FileSystem;
import sys.io.File;

class FunkEngineTests
{
	public static function main():Void
	{
		testResourceOwnership();
		testPreloadQueue();
		testPreloaderAndDiagnostics();
		testDiagnosticReports();
		testBuildHistory();
		testBuildProcess();
		ReleaseCatalogTests.run();
		trace("Funk Engine infrastructure tests passed.");
	}

	static function testResourceOwnership():Void
	{
		var tracker = new ResourceTracker();
		var memory = new MemoryManager(tracker);
		assert(memory.trackAsset("image:test", "image", "menu", 400), "First resource request was not recorded.");
		assert(!memory.trackAsset("image:test", "image", "menu", 400), "Duplicate resource was incorrectly treated as new.");
		assert(memory.acquire("image:test", "gameplay"), "Shared resource could not be acquired.");
		assert(tracker.statistics().duplicateRequests == 1, "Duplicate resource request was not counted.");
		assert(!tracker.canUnload("image:test"), "Owned resource was marked unloadable.");

		var unloaded = false;
		assert(!tracker.unload("image:test", () -> { unloaded = true; return true; }), "Active resource was unloaded.");
		assert(!unloaded, "Unload callback ran for an active resource.");
		assert(!memory.release("image:test", "menu"), "Shared resource became unused while still owned.");
		assert(!tracker.canUnload("image:test"), "Shared resource became unloadable while still owned.");
		assert(memory.release("image:test", "gameplay"), "Final ownership release was not recognized.");
		assert(tracker.unload("image:test", () -> { unloaded = true; return true; }), "Unused resource did not unload.");
		assert(unloaded, "Unused resource unload callback was not invoked.");
		assert(memory.statistics().trackedResources == 0, "Unloaded resource remained tracked.");
	}

	static function testPreloadQueue():Void
	{
		var queue = new PreloadQueue();
		assert(queue.enqueue("optional", PreloadPriority.NONESSENTIAL), "Could not enqueue optional item.");
		assert(queue.enqueue("gameplay", PreloadPriority.REQUIRED_GAMEPLAY), "Could not enqueue gameplay item.");
		assert(!queue.enqueue("gameplay", PreloadPriority.REQUIRED_GAMEPLAY), "Duplicate request was accepted.");
		assert(queue.enqueue("cancel-me", PreloadPriority.STAGE), "Could not enqueue cancellable item.");
		assert(queue.cancel("cancel-me"), "Queued item could not be cancelled.");

		var first = queue.takeNext();
		var second = queue.takeNext();
		assert(first != null && first.id == "gameplay", "Priority order was not honored.");
		assert(second != null && second.id == "optional", "Stable queue did not return remaining item.");
		assert(queue.status("cancel-me") == PreloadStatus.CANCELLED, "Cancelled item status was not retained.");
	}

	static function testPreloaderAndDiagnostics():Void
	{
		var diagnostics = new DiagnosticManager();
		var preloader = new AssetPreloader(diagnostics);
		assert(preloader.enqueue("missing", PreloadPriority.REQUIRED_GAMEPLAY, () -> false), "Failed to queue validation case.");
		assert(preloader.processNext() == PreloadStatus.FAILED, "Missing asset was not reported as failed.");
		var foundMissing = diagnostics.all().filter((item) -> item.category == "MISSING_ASSET");
		assert(foundMissing.length == 1, "Missing asset diagnostic was not recorded.");

		assert(preloader.enqueue("cached", PreloadPriority.CHARACTER, () -> true, () -> true), "Failed to queue cached item.");
		assert(preloader.processNext() == PreloadStatus.CACHED, "Cached item was loaded again.");
		assert(preloader.enqueue("loaded", PreloadPriority.STAGE, () -> true, () -> false, () -> true), "Failed to queue load case.");
		assert(preloader.processNext() == PreloadStatus.LOADED, "Successful preload did not complete.");
	}

	static function testDiagnosticReports():Void
	{
		var manager = new DiagnosticManager();
		manager.add(DiagnosticSeverity.WARNING, "CONFIGURATION", "token=abc123 password:open-sesame", "test");
		var reportDirectory = haxe.io.Path.join([Sys.getEnv("TEMP"), 'funk-engine-test-${Date.now().getTime()}']);
		var logger = new ErrorLogger(reportDirectory);
		var textPath = logger.writeText(manager.all());
		var jsonPath = logger.writeJson(manager.all());
		var text = File.getContent(textPath);
		var json = File.getContent(jsonPath);
		assert(text.indexOf("abc123") < 0 && text.indexOf("open-sesame") < 0, "TXT report leaked a credential-like value.");
		assert(json.indexOf("abc123") < 0 && json.indexOf("open-sesame") < 0, "JSON report leaked a credential-like value.");
		assert(json.indexOf("0.51") >= 0, "JSON report omitted the engine version.");
		FileSystem.deleteFile(textPath);
		FileSystem.deleteFile(jsonPath);
		FileSystem.deleteDirectory(reportDirectory);
	}

	static function testBuildHistory():Void
	{
		var root = haxe.io.Path.join([Sys.getEnv("TEMP"), 'funk-engine-history-test-${Date.now().getTime()}']);
		FileSystem.createDirectory(root);
		var logDirectory = haxe.io.Path.join([root, "builds"]);
		FileSystem.createDirectory(logDirectory);
		var historyPath = haxe.io.Path.join([root, "history.json"]);
		var history = new BuildHistory(historyPath, 2);
		for (i in 0...3)
		{
			var logPath = haxe.io.Path.join([logDirectory, 'build-$i.log']);
			File.saveContent(logPath, "observed compiler output");
			history.record(new BuildResult('id-$i', "0.51", "windows", "start-$i", "end-$i",
				10, i == 1 ? 1 : 0, i == 1 ? BuildStatus.FAILED : BuildStatus.SUCCEEDED,
				i == 1 ? 1 : 0, 0, logPath, i != 1));
		}
		assert(history.all().length == 2, "Build history retention limit was not enforced.");
		assert(!FileSystem.exists(haxe.io.Path.join([logDirectory, "build-0.log"])),
			"Expired build log was not pruned.");

		var restored = new BuildHistory(historyPath, 2);
		assert(restored.all("windows", BuildStatus.FAILED).length == 1, "History filtering or persistence failed.");
		var exportPath = haxe.io.Path.join([root, "export.json"]);
		restored.exportJson(exportPath);
		assert(FileSystem.exists(exportPath), "History export was not written.");

		var corruptedPath = haxe.io.Path.join([root, "corrupted.json"]);
		File.saveContent(corruptedPath, "{invalid");
		var recoveryObserved = false;
		new BuildHistory(corruptedPath, 2, (_) -> recoveryObserved = true);
		assert(recoveryObserved, "Corrupted history was recovered without a diagnostic.");
		assert(FileSystem.exists(corruptedPath + ".corrupt"), "Corrupted history was not preserved.");

		for (i in 1...3)
		{
			var remainingLog = haxe.io.Path.join([logDirectory, 'build-$i.log']);
			if (FileSystem.exists(remainingLog)) FileSystem.deleteFile(remainingLog);
		}
		FileSystem.deleteFile(historyPath);
		FileSystem.deleteFile(exportPath);
		if (FileSystem.exists(corruptedPath)) FileSystem.deleteFile(corruptedPath);
		if (FileSystem.exists(corruptedPath + ".corrupt")) FileSystem.deleteFile(corruptedPath + ".corrupt");
		FileSystem.deleteDirectory(logDirectory);
		FileSystem.deleteDirectory(root);
	}

	static function testBuildProcess():Void
	{
		var success = runBuildProcess(["run", "lime", "--version"], "haxelib",
			"funk-engine-process-success");
		assert(success.result.status == BuildStatus.SUCCEEDED && success.result.exitCode == 0,
			"Successful Haxelib process result was not recorded.");
		assert(success.log.indexOf("Lime Command-Line Tools") >= 0,
			"Standard output was not persisted.");

		var failed = runBuildProcess(["run", "lime", "not-a-command"], "haxelib",
			"funk-engine-process-failure");
		assert(failed.result.status == BuildStatus.FAILED && failed.result.exitCode != 0,
			"Compiler process failure exit was not recorded.");
		assert(failed.result.errorCount > 0 && failed.log.indexOf("[stderr]") >= 0,
			"Standard error was not captured and classified.");

		var root = haxe.io.Path.join([Sys.getEnv("TEMP"), 'funk-engine-process-cancel-${Date.now().getTime()}']);
		FileSystem.createDirectory(root);
		var historyPath = haxe.io.Path.join([root, "history.json"]);
		var history = new BuildHistory(historyPath, 2);
		var manager = new BuildManager(root, history, "C:\\Windows\\System32\\ping.exe",
			["-n", "30", "127.0.0.1"]);
		manager.start("windows");
		assert(manager.cancelAndWait(), "Running compiler process was not cancellable.");
		assert(history.all()[0].status == BuildStatus.CANCELLED, "Cancelled process result was not recorded.");
		cleanupBuildTest(root, historyPath, history.all());
	}

	static function runBuildProcess(args:Array<String>, executable:String, prefix:String):{
		var result:BuildResult;
		var log:String;
		var events:Array<BuildEvent>;
	}
	{
		var root = haxe.io.Path.join([Sys.getEnv("TEMP"), '$prefix-${Date.now().getTime()}']);
		FileSystem.createDirectory(root);
		var historyPath = haxe.io.Path.join([root, "history.json"]);
		var history = new BuildHistory(historyPath, 2);
		var manager = new BuildManager(root, history, executable, args);
		manager.start("windows");
		var deadline = Sys.time() + 10;
		while (manager.isRunning && Sys.time() < deadline)
			Sys.sleep(0.01);
		assert(!manager.isRunning, "Supervised process did not finish in time.");
		var events = manager.pollEvents();
		var result = history.all()[0];
		var log = File.getContent(result.logPath);
		cleanupBuildTest(root, historyPath, history.all());
		return {result: result, log: log, events: events};
	}

	static function cleanupBuildTest(root:String, historyPath:String, results:Array<BuildResult>):Void
	{
		for (result in results)
			if (FileSystem.exists(result.logPath)) FileSystem.deleteFile(result.logPath);
		if (FileSystem.exists(historyPath)) FileSystem.deleteFile(historyPath);
		if (FileSystem.exists(historyPath + ".previous")) FileSystem.deleteFile(historyPath + ".previous");
		var logsDirectory = haxe.io.Path.join([root, "logs", "builds"]);
		if (FileSystem.exists(logsDirectory)) FileSystem.deleteDirectory(logsDirectory);
		var parentLogsDirectory = haxe.io.Path.join([root, "logs"]);
		if (FileSystem.exists(parentLogsDirectory)) FileSystem.deleteDirectory(parentLogsDirectory);
		FileSystem.deleteDirectory(root);
	}

	static function assert(condition:Bool, message:String):Void
	{
		if (!condition) throw new haxe.Exception(message);
	}
}
