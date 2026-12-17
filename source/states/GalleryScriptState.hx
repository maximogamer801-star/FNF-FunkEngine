package states;

import backend.MusicBeatState;
import backend.Paths;
import states.AlisonDialogueSubState;
import states.gallery.ComputerState;
import states.gallery.MusicPlayerState;
#if DISCORD_ALLOWED
import backend.Discord.DiscordClient;
#end
#if HSCRIPT_ALLOWED
import psychlua.HScript;
#end

class GalleryScriptState extends MusicBeatState
{
	final scriptPath:String;
	#if HSCRIPT_ALLOWED
	var script:HScript;
	#end

	public function new(scriptPath:String)
	{
		super();
		this.scriptPath = scriptPath;
	}

	override function create():Void
	{
		super.create();

		#if HSCRIPT_ALLOWED
		var source = Paths.getTextFromFile(scriptPath);
		if (source == null)
			throw new haxe.Exception('Could not load gallery script asset "$scriptPath".');

		script = new HScript(null, source);
		script.set("GalleryState", GalleryState);
		script.set("ComputerState", ComputerState);
		script.set("MusicPlayerState", MusicPlayerState);
		script.set("MusicBeatState", MusicBeatState);
		script.set("AlisonDialogueSubState", AlisonDialogueSubState);
		script.set("MainMenuState", MainMenuState);
		script.set("Main", Main);
		#if DISCORD_ALLOWED
		script.set("DiscordClient", DiscordClient);
		#else
		script.set("DiscordClient", null);
		#end

		if (!script.exists("onCreate"))
			throw new haxe.Exception('Gallery script "$scriptPath" does not define onCreate().');
		script.call("onCreate");
		#else
		throw new haxe.Exception("Gallery scripts require the desktop HScript runtime.");
		#end
	}

	override function update(elapsed:Float):Void
	{
		super.update(elapsed);
		#if HSCRIPT_ALLOWED
		if (script != null && script.exists("onUpdate"))
			script.call("onUpdate", [elapsed]);
		#end
	}

	override function destroy():Void
	{
		#if HSCRIPT_ALLOWED
		if (script != null)
		{
			if (script.exists("onDestroy"))
				script.call("onDestroy");
			script.destroy();
			script = null;
		}
		#end
		super.destroy();
	}
}
