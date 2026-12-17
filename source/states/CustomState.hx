package states;

import backend.MusicBeatState;
#if HSCRIPT_ALLOWED
import psychlua.HScript;
#end
#if sys
import sys.FileSystem;
#end

class CustomState extends MusicBeatState
{
	public static var dataSelect:Dynamic = false;
	public var scriptPath(default, null):String;

	#if HSCRIPT_ALLOWED
	var script:HScript;
	#end

	public function new()
	{
		super();
	}

	public function setScriptPath(path:String):Void
	{
		if(path == null || path.length == 0)
			throw new haxe.Exception('CustomState requires a non-empty HScript path.');

		scriptPath = path;
	}

	override function create():Void
	{
		if(scriptPath == null)
			throw new haxe.Exception('CustomState has no HScript path.');

		#if HSCRIPT_ALLOWED
		#if sys
		if(!FileSystem.exists(scriptPath))
			throw new haxe.Exception('Could not find custom state script "$scriptPath".');
		#end
		#else
		throw new haxe.Exception('Custom states require the HScript runtime.');
		#end

		super.create();

		#if HSCRIPT_ALLOWED
		script = new HScript(null, scriptPath);
		if(script.exists('onCreate'))
			script.call('onCreate');
		#end
	}

	override function update(elapsed:Float):Void
	{
		super.update(elapsed);

		#if HSCRIPT_ALLOWED
		if(script != null && script.exists('onUpdate'))
			script.call('onUpdate', [elapsed]);
		#end
	}

	override function destroy():Void
	{
		#if HSCRIPT_ALLOWED
		if(script != null)
		{
			if(script.exists('onDestroy'))
				script.call('onDestroy');
			script.destroy();
			script = null;
		}
		#end

		super.destroy();
	}
}
