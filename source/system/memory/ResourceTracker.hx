package system.memory;

#if target.threaded
import sys.thread.Mutex;
#end

typedef ResourceInfo =
{
	var id:String;
	var kind:String;
	var estimatedBytes:Int;
	var owners:Array<String>;
	var duplicateRequests:Int;
	var loadedAt:String;
}

typedef ResourceStatistics =
{
	var trackedResources:Int;
	var ownedResources:Int;
	var unownedResources:Int;
	var duplicateRequests:Int;
	var estimatedBytes:Int;
}

/**
 * Tracks resource ownership without unloading anything implicitly.
 */
class ResourceTracker
{
	final resources:Map<String, ResourceInfo> = new Map();
	final lock:ResourceLock = new ResourceLock();

	public function new() {}

	public function track(id:String, kind:String, owner:String, ?estimatedBytes:Int = 0):Bool
	{
		if (id == null || id.length == 0)
			throw new haxe.Exception("A resource ID is required.");
		if (owner == null || owner.length == 0)
			throw new haxe.Exception("A resource owner is required.");

		lock.acquire();
		var resource = resources.get(id);
		var isNew = resource == null;
		if (isNew)
		{
			resource = {
				id: id,
				kind: kind,
				estimatedBytes: estimatedBytes < 0 ? 0 : estimatedBytes,
				owners: [],
				duplicateRequests: 0,
				loadedAt: Date.now().toString()
			};
			resources.set(id, resource);
		}
		else
		{
			resource.duplicateRequests++;
		}

		if (!resource.owners.contains(owner))
			resource.owners.push(owner);
		lock.release();
		return isNew;
	}

	public function acquire(id:String, owner:String):Bool
	{
		lock.acquire();
		var resource = resources.get(id);
		if (resource == null)
		{
			lock.release();
			return false;
		}
		if (!resource.owners.contains(owner))
			resource.owners.push(owner);
		lock.release();
		return true;
	}

	public function release(id:String, owner:String):Bool
	{
		lock.acquire();
		var resource = resources.get(id);
		if (resource == null)
		{
			lock.release();
			return false;
		}
		resource.owners.remove(owner);
		var unused = resource.owners.length == 0;
		lock.release();
		return unused;
	}

	public function releaseOwner(owner:String):Array<String>
	{
		lock.acquire();
		var nowUnused:Array<String> = [];
		for (resource in resources)
			if (resource.owners.remove(owner) && resource.owners.length == 0)
				nowUnused.push(resource.id);
		lock.release();
		return nowUnused;
	}

	public function canUnload(id:String):Bool
	{
		lock.acquire();
		var resource = resources.get(id);
		var result = resource != null && resource.owners.length == 0;
		lock.release();
		return result;
	}

	public function unload(id:String, unloadResource:Void->Bool):Bool
	{
		lock.acquire();
		var resource = resources.get(id);
		if (resource == null || resource.owners.length != 0)
		{
			lock.release();
			return false;
		}
		var succeeded:Bool;
		try
		{
			succeeded = unloadResource();
		}
		catch (error:Dynamic)
		{
			lock.release();
			throw error;
		}
		if (!succeeded)
		{
			lock.release();
			return false;
		}
		resources.remove(id);
		lock.release();
		return true;
	}

	public function findUnused():Array<ResourceInfo>
	{
		lock.acquire();
		var result = [for (resource in resources) if (resource.owners.length == 0) copyResource(resource)];
		lock.release();
		return result;
	}

	public function get(id:String):Null<ResourceInfo>
	{
		lock.acquire();
		var resource = resources.get(id);
		var copy = resource == null ? null : copyResource(resource);
		lock.release();
		return copy;
	}

	public function snapshot():Array<ResourceInfo>
	{
		lock.acquire();
		var result = [for (resource in resources) copyResource(resource)];
		lock.release();
		return result;
	}

	public function statistics():ResourceStatistics
	{
		lock.acquire();
		var owned = 0;
		var unused = 0;
		var duplicates = 0;
		var bytes = 0;
		for (resource in resources)
		{
			if (resource.owners.length == 0) unused++; else owned++;
			duplicates += resource.duplicateRequests;
			bytes += resource.estimatedBytes;
		}
		var result = {
			trackedResources: owned + unused,
			ownedResources: owned,
			unownedResources: unused,
			duplicateRequests: duplicates,
			estimatedBytes: bytes
		};
		lock.release();
		return result;
	}

	static function copyResource(resource:ResourceInfo):ResourceInfo
		return {
			id: resource.id,
			kind: resource.kind,
			estimatedBytes: resource.estimatedBytes,
			owners: resource.owners.copy(),
			duplicateRequests: resource.duplicateRequests,
			loadedAt: resource.loadedAt
		};
}

private class ResourceLock
{
	#if target.threaded
	final mutex:Mutex = new Mutex();
	#end

	public function new() {}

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
