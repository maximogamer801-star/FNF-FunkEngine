package trinity;

import backend.CoolUtil;
import flixel.util.FlxSave;
import trinity.VirtualFileSystem.VirtualFileRecord;

typedef TrinitySavePayload =
{
	var version:Int;
	var amilyExists:Bool;
	var corruptedFileExists:Bool;
	var amilyDecision:String;
	var trinityLocked:Bool;
	var inLucidParadiseReached:Bool;
	var virtualFilesSnapshot:Array<VirtualFileRecord>;
}

class TrinitySave
{
	public static inline var SAVE_NAME:String = "trinity_vs_7a";
	public static inline var CURRENT_VERSION:Int = 1;

	public static inline var DECISION_NONE:String = "NONE";
	public static inline var DECISION_YES:String = "YES";
	public static inline var DECISION_NO:String = "NO";

	private static var flxSave:FlxSave;
	public static var data(default, null):TrinitySavePayload;
	public static var isInitialized(default, null):Bool = false;

	public static function init():Void
	{
		if (isInitialized)
			return;

		flxSave = new FlxSave();
		flxSave.bind(SAVE_NAME, CoolUtil.getSavePath());
		load();
		isInitialized = true;
	}

	private static function createDefaultPayload():TrinitySavePayload
	{
		VirtualFileSystem.initDefault();
		return {
			version: CURRENT_VERSION,
			amilyExists: true,
			corruptedFileExists: false,
			amilyDecision: DECISION_NONE,
			trinityLocked: false,
			inLucidParadiseReached: false,
			virtualFilesSnapshot: VirtualFileSystem.exportSnapshot()
		};
	}

	public static function load():Void
	{
		if (flxSave == null || flxSave.data.payload == null)
		{
			data = createDefaultPayload();
			save();
			return;
		}

		data = cast flxSave.data.payload;
		VirtualFileSystem.importSnapshot(data.virtualFilesSnapshot);
	}

	public static function save():Bool
	{
		if (flxSave == null)
			return false;

		data.virtualFilesSnapshot = VirtualFileSystem.exportSnapshot();
		flxSave.data.payload = data;
		return flxSave.flush();
	}

	public static function recordAmilyYes():Bool
	{
		VirtualFileSystem.applyAmilyReplacement();
		data.amilyExists = false;
		data.corruptedFileExists = true;
		data.amilyDecision = DECISION_YES;
		data.trinityLocked = false;
		return save();
	}

	public static function recordAmilyNo():Bool
	{
		data.amilyDecision = DECISION_NO;
		data.trinityLocked = true;
		return save();
	}

	public static function markLucidParadiseReached():Bool
	{
		data.inLucidParadiseReached = true;
		return save();
	}

	public static function recoverAll():Bool
	{
		VirtualFileSystem.resetToDefault();
		data.amilyExists = true;
		data.corruptedFileExists = false;
		data.amilyDecision = DECISION_NONE;
		data.trinityLocked = false;
		data.inLucidParadiseReached = false;
		return save();
	}

	public static inline function isTrinitySong(songName:String):Bool
	{
		if (songName == null)
			return false;
		var normalized:String = StringTools.replace(songName.toLowerCase(), " ", "-");
		return normalized == "trinity-encore" || normalized == "trinity";
	}
}