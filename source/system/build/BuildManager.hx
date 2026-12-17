package system.build;

import backend.FunkVersion;
import backend.FunkConfig;
import system.build.BuildResult.BuildStatus;
import haxe.io.Eof;
import haxe.io.Path;
import sys.FileSystem;
import sys.io.File;

#if target.threaded
import sys.thread.Lock;
import sys.thread.Mutex;
#end

#if sys
import sys.io.Process;
#end

#if (sys && target.threaded)
import sys.thread.Thread;
#end

enum abstract BuildEventType(String) from String to String
{
	var PROCESS_STARTED = "PROCESS STARTED";
	var OUTPUT_RECEIVED = "OUTPUT RECEIVED";
	var COMPILATION_ERROR = "COMPILATION ERROR";
	var PROCESS_FINISHED = "PROCESS FINISHED";
	var ARTIFACT_VERIFIED = "ARTIFACT VERIFIED";
}

typedef BuildEvent =
{
	var type:BuildEventType;
	var text:String;
	var isError:Bool;
	var ?result:BuildResult;
}

/**
 * Runs and supervises the repository's real Haxe/Lime build in a worker thread.
 */
class BuildManager
{
	public static inline var DEFAULT_TARGET:String = "windows";

	final projectRoot:String;
	final history:BuildHistory;
	final logDirectory:String;
	final processCommand:String;
	final commandArguments:Null<Array<String>>;
	final eventMutex:BuildLock;
	final events:Array<BuildEvent> = [];
	var active:Bool = false;
	var cancellationRequested:Bool = false;
	var buildTarget:String;
	var buildId:String;
	var started:Date;
	var logPath:String;
	var errorCount:Int = 0;
	var warningCount:Int = 0;
	var loggedBytes:Int = 0;

	#if (sys && target.threaded)
	var worker:Thread;
	var workerDone:Lock;
	var process:Process;
	var processMutex:Mutex;
	#end

	public var isRunning(get, never):Bool;
	inline function get_isRunning():Bool return active;

	public function new(projectRoot:String, ?history:BuildHistory, ?processCommand:String, ?commandArguments:Array<String>)
	{
		this.projectRoot = FileSystem.fullPath(projectRoot);
		this.logDirectory = Path.join([this.projectRoot, "logs", "builds"]);
		this.processCommand = processCommand == null ? "haxelib" : processCommand;
		this.commandArguments = commandArguments == null ? null : commandArguments.copy();
		this.eventMutex = new BuildLock();
		this.history = history == null
			? new BuildHistory(Path.join([this.projectRoot, "logs", "build-history.json"]), null, reportRecovery)
			: history;
		#if (sys && target.threaded)
		this.processMutex = new Mutex();
		#end
	}

	public function start(?target:String = DEFAULT_TARGET):String
	{
		if (active)
			throw new haxe.Exception("A build is already running.");
		if (!FileSystem.exists(projectRoot))
			throw new haxe.Exception('Project root does not exist: $projectRoot');

		#if (sys && target.threaded)
		buildTarget = target;
		buildId = 'build-${Date.now().getTime()}';
		started = Date.now();
		logPath = Path.join([logDirectory, '$buildId.log']);
		errorCount = 0;
		warningCount = 0;
		loggedBytes = 0;
		cancellationRequested = false;
		active = true;
		var parentDirectory = Path.directory(logDirectory);
		if (!FileSystem.exists(parentDirectory)) FileSystem.createDirectory(parentDirectory);
		if (!FileSystem.exists(logDirectory)) FileSystem.createDirectory(logDirectory);
		File.saveContent(logPath, 'Funk Engine ${FunkVersion.VERSION} build\nTarget: $target\nCommand: $processCommand ${arguments().join(" ")}\nStarted: ${started.toString()}\n');
		pushEvent(PROCESS_STARTED, 'Starting process: $processCommand ${arguments().join(" ")}', false);
		workerDone = new Lock();
		worker = Thread.create(runBuild);
		return buildId;
		#elseif sys
		buildTarget = target;
		buildId = 'build-${Date.now().getTime()}';
		started = Date.now();
		logPath = Path.join([logDirectory, '$buildId.log']);
		errorCount = 0;
		warningCount = 0;
		loggedBytes = 0;
		cancellationRequested = false;
		active = true;
		if (!FileSystem.exists(Path.directory(logDirectory))) FileSystem.createDirectory(Path.directory(logDirectory));
		if (!FileSystem.exists(logDirectory)) FileSystem.createDirectory(logDirectory);
		File.saveContent(logPath, 'Funk Engine ${FunkVersion.VERSION} build\nTarget: $target\nCommand: $processCommand ${arguments().join(" ")}\nStarted: ${started.toString()}\n');
		pushEvent(PROCESS_STARTED, 'Starting process: $processCommand ${arguments().join(" ")}', false);
		runBuildSynchronously();
		return buildId;
		#else
		throw new haxe.Exception("Build supervision requires a sys.thread-capable desktop target.");
		#end
	}

	public function cancel():Bool
	{
		if (!active) return false;
		cancellationRequested = true;
		#if (sys && target.threaded)
		processMutex.acquire();
		var runningProcess = process;
		processMutex.release();
		if (runningProcess != null)
		{
			var code = runningProcess.exitCode(false);
			if (code == null)
			{
				runningProcess.kill();
				pushEvent(OUTPUT_RECEIVED, "Cancellation requested for the supervised compiler process.", true);
			}
		}
		#end
		return true;
	}

	public function cancelAndWait():Bool
	{
		if (!cancel()) return false;
		#if (sys && target.threaded)
		if (worker != null)
		{
			workerDone.wait();
			worker = null;
		}
		#end
		return true;
	}

	public function pollEvents():Array<BuildEvent>
	{
		eventMutex.acquire();
		var result = events.copy();
		events.resize(0);
		eventMutex.release();
		return result;
	}

	public function historyEntries(?target:String, ?status:BuildStatus):Array<BuildResult>
		return history.all(target, status);

	#if (sys && target.threaded)
	function runBuild():Void
	{
		var oldDirectory = Sys.getCwd();
		var processHandle:Process = null;
		var exitCode:Null<Int> = null;
		var status:BuildStatus = BuildStatus.FAILED;
		var stdoutThread:Thread = null;
		var stderrThread:Thread = null;
		var stdoutDone = new Lock();
		var stderrDone = new Lock();
		var failure:String = null;
		try
		{
			Sys.setCwd(projectRoot);
			processHandle = new Process(processCommand, arguments());
			processMutex.acquire();
			process = processHandle;
			var killImmediately = cancellationRequested;
			processMutex.release();
			if (killImmediately) processHandle.kill();
			stdoutThread = Thread.create(() -> {
				readOutput(processHandle.stdout, false);
				stdoutDone.release();
			});
			stderrThread = Thread.create(() -> {
				readOutput(processHandle.stderr, true);
				stderrDone.release();
			});
			exitCode = processHandle.exitCode();
			stdoutDone.wait();
			stderrDone.wait();
			if (cancellationRequested)
				status = BuildStatus.CANCELLED;
			else
				status = exitCode == 0 ? BuildStatus.SUCCEEDED : BuildStatus.FAILED;
		}
		catch (error:Dynamic)
		{
			failure = Std.string(error);
			status = BuildStatus.START_FAILED;
			appendLog('Build process failure: $failure\n');
			pushEvent(COMPILATION_ERROR, failure, true);
		}
		if (processHandle != null)
		{
			processMutex.acquire();
			process = null;
			processMutex.release();
			processHandle.close();
		}
		Sys.setCwd(oldDirectory);
		var artifactVerified = status == BuildStatus.SUCCEEDED && verifyArtifact(buildTarget);
		if (artifactVerified)
			pushEvent(ARTIFACT_VERIFIED, 'Build artifact verified for target $buildTarget.', false);

		var ended = Date.now();
		var result = new BuildResult(
			buildId, FunkVersion.VERSION, buildTarget, started.toString(), ended.toString(),
			ended.getTime() - started.getTime(), exitCode, status, errorCount, warningCount,
			logPath, artifactVerified
		);
		appendLog('Finished: ${ended.toString()}\nExit code: ${exitCode == null ? "not available" : Std.string(exitCode)}\nResult: $status\nArtifact verified: $artifactVerified\n');
		history.record(result);
		active = false;
		pushEvent(PROCESS_FINISHED, failure == null ? 'Build ended with status $status.' : failure, status != BuildStatus.SUCCEEDED, result);
		workerDone.release();
	}

	function readOutput(input:haxe.io.Input, isError:Bool):Void
	{
		while (true)
		{
			var line:String;
			try
			{
				line = input.readLine();
			}
			catch (error:Eof)
			{
				break;
			}
			recordOutput(line, isError);
		}
	}

	function appendLog(text:String):Void
	{
		eventMutex.acquire();
		var bytes = haxe.io.Bytes.ofString(text);
		var marker = "\n[log limit reached; remaining process output is still captured by the UI]\n";
		var markerBytes = haxe.io.Bytes.ofString(marker);
		var limit = FunkConfig.maxBuildLogBytes;
		if (loggedBytes < limit)
		{
			var permitted = Std.int(Math.min(bytes.length, limit - loggedBytes));
			var output = File.append(logPath, true);
			output.writeBytes(bytes, 0, permitted);
			output.close();
			loggedBytes += permitted;
			if (permitted < bytes.length && loggedBytes + markerBytes.length <= limit)
			{
				var outputMarker = File.append(logPath, true);
				outputMarker.writeBytes(markerBytes, 0, markerBytes.length);
				outputMarker.close();
				loggedBytes += markerBytes.length;
			}
		}
		eventMutex.release();
	}

	#end

	#if (sys && !target.threaded)
	function runBuildSynchronously():Void
	{
		var oldDirectory = Sys.getCwd();
		var processHandle:Process = null;
		var exitCode:Null<Int> = null;
		var status:BuildStatus = BuildStatus.FAILED;
		var failure:String = null;
		try
		{
			Sys.setCwd(projectRoot);
			processHandle = new Process(processCommand, arguments());
			readOutputSynchronously(processHandle.stdout, false);
			readOutputSynchronously(processHandle.stderr, true);
			exitCode = processHandle.exitCode();
			status = exitCode == 0 ? BuildStatus.SUCCEEDED : BuildStatus.FAILED;
		}
		catch (error:Dynamic)
		{
			failure = Std.string(error);
			status = BuildStatus.START_FAILED;
			appendLog('Build process failure: $failure\n');
			pushEvent(COMPILATION_ERROR, failure, true);
		}
		if (processHandle != null) processHandle.close();
		Sys.setCwd(oldDirectory);
		var artifactVerified = status == BuildStatus.SUCCEEDED && verifyArtifact(buildTarget);
		if (artifactVerified)
			pushEvent(ARTIFACT_VERIFIED, 'Build artifact verified for target $buildTarget.', false);
		var ended = Date.now();
		var result = new BuildResult(buildId, FunkVersion.VERSION, buildTarget, started.toString(), ended.toString(),
			ended.getTime() - started.getTime(), exitCode, status, errorCount, warningCount, logPath, artifactVerified);
		appendLog('Finished: ${ended.toString()}\nExit code: $exitCode\nResult: $status\nArtifact verified: $artifactVerified\n');
		history.record(result);
		active = false;
		pushEvent(PROCESS_FINISHED, failure == null ? 'Process ended with status $status.' : failure,
			status != BuildStatus.SUCCEEDED, result);
	}

	function readOutputSynchronously(input:haxe.io.Input, isError:Bool):Void
	{
		while (true)
		{
			try
			{
				recordOutput(input.readLine(), isError);
			}
			catch (error:Eof)
			{
				return;
			}
		}
	}
	#end

	function arguments():Array<String>
		return commandArguments == null
			? ["run", "lime", "build", buildTarget, "-release"]
			: commandArguments.copy();

	function verifyArtifact(target:String):Bool
	{
		if (commandArguments != null) return false;
		var binaryDirectory = Path.join([projectRoot, "export", "release", target, "bin"]);
		if (!FileSystem.exists(binaryDirectory) || !FileSystem.isDirectory(binaryDirectory))
			return false;
		if (target == "windows")
			return FileSystem.exists(Path.join([binaryDirectory, "FunkEngine.exe"]));
		return FileSystem.readDirectory(binaryDirectory).length > 0;
	}

	function recordOutput(line:String, isError:Bool):Void
	{
		var lineIsError = ~/(\berror\b|\bfatal\b)/i.match(line);
		var lineIsWarning = ~/\bwarning\b/i.match(line);
		eventMutex.acquire();
		if (lineIsWarning) warningCount++;
		if (lineIsError) errorCount++;
		eventMutex.release();
		appendLog((isError ? "[stderr] " : "") + line + "\n");
		pushEvent(lineIsError ? COMPILATION_ERROR : OUTPUT_RECEIVED, line, isError || lineIsError);
	}

	function pushEvent(type:BuildEventType, text:String, isError:Bool, ?result:BuildResult):Void
	{
		eventMutex.acquire();
		events.push({type: type, text: text, isError: isError, result: result});
		eventMutex.release();
	}

	function reportRecovery(message:String):Void
		pushEvent(OUTPUT_RECEIVED, message, true);
}

private class BuildLock
{
	#if target.threaded
	final mutex:Mutex;
	#end

	public function new()
	{
		#if target.threaded
		mutex = new Mutex();
		#end
	}

	public inline function acquire():Void
	{
		#if target.threaded
		mutex.acquire();
		#end
	}

	public inline function release():Void
	{
		#if target.threaded
		mutex.release();
		#end
	}
}
