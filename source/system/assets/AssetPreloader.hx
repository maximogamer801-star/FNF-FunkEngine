package system.assets;

import system.errors.DiagnosticManager;
import system.errors.ErrorDetector;
import system.errors.Diagnostic.DiagnosticSeverity;
import system.assets.PreloadQueue.PreloadPriority;
import system.assets.PreloadQueue.PreloadRequest;
import system.assets.PreloadQueue.PreloadStatus;

/**
 * Runs validated preload requests when the caller's thread and loading budget permit.
 */
class AssetPreloader
{
	public final queue:PreloadQueue;
	final detector:ErrorDetector;

	public function new(?diagnostics:DiagnosticManager)
	{
		queue = new PreloadQueue();
		detector = diagnostics == null ? null : new ErrorDetector(diagnostics);
	}

	public function enqueue(
		id:String,
		priority:PreloadPriority,
		?isValid:Void->Bool,
		?isCached:Void->Bool,
		?load:Void->Bool
	):Bool
		return queue.enqueue(id, priority, isValid, isCached, load);

	public inline function cancel(id:String):Bool
		return queue.cancel(id);

	public inline function takeNext():Null<PreloadRequest>
		return queue.takeNext();

	public function execute(request:PreloadRequest):Bool
	{
		if (!request.isValid())
		{
			queue.finish(request, FAILED, "Resource validation failed.");
			if (detector != null) detector.missingAsset(request.id);
			return false;
		}
		if (request.isCached())
		{
			queue.finish(request, CACHED);
			return true;
		}
		try
		{
			var succeeded = request.load();
			queue.finish(request, succeeded ? LOADED : FAILED, succeeded ? null : "Loader returned failure.");
			if (!succeeded && detector != null)
				detector.subsystemFailure("assets", 'Preload failed: ${request.id}');
			return succeeded;
		}
		catch (error:Dynamic)
		{
			queue.finish(request, FAILED, Std.string(error));
			if (detector != null)
				detector.subsystemFailure("assets", 'Preload failed for ${request.id}: $error');
			throw error;
		}
	}

	public function processNext():Null<PreloadStatus>
	{
		var request = queue.takeNext();
		if (request == null) return null;
		execute(request);
		return request.status;
	}
}
