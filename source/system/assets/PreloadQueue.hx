package system.assets;

#if target.threaded
import sys.thread.Mutex;
#end

enum abstract PreloadPriority(Int) from Int to Int
{
	var REQUIRED_GAMEPLAY = 0;
	var CHARACTER = 1;
	var STAGE = 2;
	var AUDIO = 3;
	var OPTIONAL_EFFECT = 4;
	var NONESSENTIAL = 5;
}

enum abstract PreloadStatus(String) from String to String
{
	var QUEUED = "QUEUED";
	var LOADING = "LOADING";
	var LOADED = "LOADED";
	var CACHED = "CACHED";
	var FAILED = "FAILED";
	var CANCELLED = "CANCELLED";
}

class PreloadRequest
{
	public final id:String;
	public final priority:PreloadPriority;
	public final sequence:Int;
	public final isValid:Void->Bool;
	public final isCached:Void->Bool;
	public final load:Void->Bool;
	public var status:PreloadStatus = QUEUED;
	public var failure:String;

	public function new(id:String, priority:PreloadPriority, sequence:Int, isValid:Void->Bool, isCached:Void->Bool, load:Void->Bool)
	{
		this.id = id;
		this.priority = priority;
		this.sequence = sequence;
		this.isValid = isValid;
		this.isCached = isCached;
		this.load = load;
	}
}

/**
 * A stable priority queue that rejects duplicate pending or active requests.
 */
class PreloadQueue
{
	final requests:Array<PreloadRequest> = [];
	final byId:Map<String, PreloadRequest> = new Map();
	final lock:QueueLock = new QueueLock();
	var sequence:Int = 0;

	public var length(get, never):Int;
	function get_length():Int
	{
		lock.acquire();
		var result = requests.length;
		lock.release();
		return result;
	}

	public function new() {}

	public function enqueue(
		id:String,
		priority:PreloadPriority,
		?isValid:Void->Bool,
		?isCached:Void->Bool,
		?load:Void->Bool
	):Bool
	{
		if (id == null || id.length == 0)
			throw new haxe.Exception("A preload request ID is required.");
		lock.acquire();
		var existing = byId.get(id);
		if (existing != null && existing.status != FAILED && existing.status != CANCELLED)
		{
			lock.release();
			return false;
		}

		sequence++;
		var request = new PreloadRequest(
			id,
			priority,
			sequence,
			isValid == null ? () -> true : isValid,
			isCached == null ? () -> false : isCached,
			load == null ? () -> true : load
		);
		requests.push(request);
		byId.set(id, request);
		lock.release();
		return true;
	}

	public function takeNext():Null<PreloadRequest>
	{
		lock.acquire();
		if (requests.length == 0)
		{
			lock.release();
			return null;
		}
		var best = 0;
		for (i in 1...requests.length)
		{
			var candidate = requests[i];
			var selected = requests[best];
			var candidatePriority = Std.int(candidate.priority);
			var selectedPriority = Std.int(selected.priority);
			if (candidatePriority < selectedPriority
				|| (candidatePriority == selectedPriority && candidate.sequence < selected.sequence))
				best = i;
		}
		var request = requests.splice(best, 1)[0];
		request.status = LOADING;
		lock.release();
		return request;
	}

	public function cancel(id:String):Bool
	{
		lock.acquire();
		var request = byId.get(id);
		if (request == null || request.status != QUEUED)
		{
			lock.release();
			return false;
		}
		requests.remove(request);
		request.status = CANCELLED;
		lock.release();
		return true;
	}

	public function finish(request:PreloadRequest, status:PreloadStatus, ?failure:String):Void
	{
		lock.acquire();
		request.status = status;
		request.failure = failure;
		if (status == LOADED || status == CACHED || status == FAILED || status == CANCELLED)
			byId.remove(request.id);
		lock.release();
	}

	public function status(id:String):Null<PreloadStatus>
	{
		lock.acquire();
		var request = byId.get(id);
		var result = request == null ? null : request.status;
		lock.release();
		return result;
	}

	public function clearPending():Void
	{
		lock.acquire();
		for (request in requests)
		{
			request.status = CANCELLED;
			byId.remove(request.id);
		}
		requests.resize(0);
		lock.release();
	}
}

private class QueueLock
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
