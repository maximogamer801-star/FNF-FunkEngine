package system.errors;

import backend.FunkConfig;
import system.errors.Diagnostic.Diagnostic;
import system.errors.Diagnostic.DiagnosticSeverity;

#if target.threaded
import sys.thread.Mutex;
#end

/**
 * Keeps a bounded, de-duplicated in-memory history of engine diagnostics.
 */
class DiagnosticManager
{
	final diagnostics:Array<Diagnostic> = [];
	final repeated:Map<String, Diagnostic> = new Map();
	final lastSeen:Map<String, Float> = new Map();
	final lock:DiagnosticLock = new DiagnosticLock();
	var nextId:Int = 0;

	public function new() {}

	public function add(
		severity:DiagnosticSeverity,
		category:String,
		message:String,
		subsystem:String,
		?filePath:String,
		?suggestedResolution:String
	):Diagnostic
	{
		lock.acquire();
		var now = Date.now();
		var key = [severity, category, message, subsystem, filePath == null ? "" : filePath].join("|");
		var existing = repeated.get(key);
		if (existing != null && now.getTime() - lastSeen.get(key) <= FunkConfig.diagnosticRepeatWindowMs)
		{
			existing.repeatCount++;
			existing.timestamp = now.toString();
			lastSeen.set(key, now.getTime());
			lock.release();
			return existing;
		}

		nextId++;
		var diagnostic:Diagnostic = {
			id: 'FE-${now.getTime()}-$nextId',
			severity: severity,
			category: category,
			message: message,
			timestamp: now.toString(),
			filePath: filePath,
			subsystem: subsystem,
			suggestedResolution: suggestedResolution,
			repeatCount: 1
		};
		diagnostics.push(diagnostic);
		repeated.set(key, diagnostic);
		lastSeen.set(key, now.getTime());

		while (diagnostics.length > FunkConfig.maxDiagnosticHistory)
		{
			var removed = diagnostics.shift();
			for (mapKey in repeated.keys())
			{
				if (repeated.get(mapKey) == removed)
				{
					repeated.remove(mapKey);
					lastSeen.remove(mapKey);
				}
			}
		}
		lock.release();
		return diagnostic;
	}

	public function all(?minimumSeverity:DiagnosticSeverity):Array<Diagnostic>
	{
		lock.acquire();
		var result = minimumSeverity == null
			? diagnostics.copy()
			: diagnostics.filter((diagnostic) -> severityRank(diagnostic.severity) >= severityRank(minimumSeverity));
		lock.release();
		return result;
	}

	public function clear():Void
	{
		lock.acquire();
		diagnostics.resize(0);
		repeated.clear();
		lastSeen.clear();
		lock.release();
	}

	static function severityRank(severity:DiagnosticSeverity):Int
	{
		return switch (severity)
		{
			case INFO: 0;
			case WARNING: 1;
			case ERROR: 2;
			case CRITICAL: 3;
			default: 0;
		}
	}

}

private class DiagnosticLock
{
	public function new() {}

	#if target.threaded
	final mutex:Mutex = new Mutex();
	#end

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
