package system.memory;

import openfl.system.System;

typedef MemoryStatistics =
{
	var trackedResources:Int;
	var ownedResources:Int;
	var unownedResources:Int;
	var duplicateRequests:Int;
	var estimatedResourceBytes:Int;
	var runtimeBytes:Float;
	var availableSystemBytes:Null<Float>;
}

/**
 * Provides conservative resource accounting and only unloads explicitly unowned assets.
 */
class MemoryManager
{
	public final tracker:ResourceTracker;

	public function new(?tracker:ResourceTracker)
	{
		this.tracker = tracker == null ? new ResourceTracker() : tracker;
	}

	public inline function trackAsset(id:String, kind:String, owner:String, ?estimatedBytes:Int = 0):Bool
		return tracker.track(id, kind, owner, estimatedBytes);

	public inline function acquire(id:String, owner:String):Bool
		return tracker.acquire(id, owner);

	public inline function release(id:String, owner:String):Bool
		return tracker.release(id, owner);

	public function releaseOwner(owner:String, unloadResource:String->Bool):Array<String>
	{
		var released:Array<String> = [];
		for (id in tracker.releaseOwner(owner))
			if (tracker.unload(id, () -> unloadResource(id)))
				released.push(id);
		return released;
	}

	public function statistics():MemoryStatistics
	{
		var tracked = tracker.statistics();
		return {
			trackedResources: tracked.trackedResources,
			ownedResources: tracked.ownedResources,
			unownedResources: tracked.unownedResources,
			duplicateRequests: tracked.duplicateRequests,
			estimatedResourceBytes: tracked.estimatedBytes,
			runtimeBytes: System.totalMemory,
			availableSystemBytes: null
		};
	}
}
