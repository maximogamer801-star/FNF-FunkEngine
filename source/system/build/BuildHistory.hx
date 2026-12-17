package system.build;

import backend.FunkConfig;
import haxe.Json;
import haxe.io.Path;
import system.build.BuildResult.BuildStatus;
import sys.FileSystem;
import sys.io.File;

/**
 * Retains bounded build metadata and removes only logs owned by expired records.
 */
class BuildHistory
{
	final filePath:String;
	final logDirectory:String;
	final maxRecords:Int;
	final onRecovery:String->Void;
	var records:Array<BuildResult> = [];

	public function new(filePath:String = "logs/build-history.json", ?maxRecords:Int, ?onRecovery:String->Void)
	{
		this.filePath = filePath;
		this.logDirectory = Path.join([Path.directory(filePath), "builds"]);
		this.maxRecords = maxRecords == null ? FunkConfig.maxBuildHistory : maxRecords;
		this.onRecovery = onRecovery;
		load();
	}

	public function all(?target:String, ?status:BuildStatus):Array<BuildResult>
	{
		return records.filter((record) ->
			(target == null || record.target == target)
			&& (status == null || record.status == status));
	}

	public function record(result:BuildResult):Void
	{
		records.push(result);
		trim();
		save();
	}

	public function exportJson(destination:String):Void
		File.saveContent(destination, Json.stringify(records.map((record) -> record.toDynamic()), null, "  "));

	function load():Void
	{
		if (!FileSystem.exists(filePath)) return;
		try
		{
			var parsed:Dynamic = Json.parse(File.getContent(filePath));
			if (!Std.isOfType(parsed, Array))
				throw new haxe.Exception("Build history root must be a JSON array.");
			for (entry in (cast parsed:Array<Dynamic>))
			{
				var record = BuildResult.fromDynamic(entry);
				if (record == null)
				{
					if (onRecovery != null) onRecovery("Skipped an invalid build history entry.");
				}
				else records.push(record);
			}
			trim();
		}
		catch (error:haxe.Exception)
		{
			if (onRecovery != null) onRecovery('Build history is corrupted and will be recovered: ${error.message}');
			var recoveryPath = '$filePath.corrupt';
			if (FileSystem.exists(recoveryPath))
				FileSystem.deleteFile(recoveryPath);
			FileSystem.rename(filePath, recoveryPath);
			records = [];
		}
	}

	function trim():Void
	{
		while (records.length > maxRecords)
		{
			var expired = records.shift();
			removeOwnedLog(expired.logPath);
		}
	}

	function removeOwnedLog(path:String):Void
	{
		if (path == null || !FileSystem.exists(path)) return;
		var expectedDirectory = normalizeAbsolute(logDirectory);
		var candidate = normalizeAbsolute(path);
		if (candidate.indexOf(expectedDirectory + "/") == 0)
			FileSystem.deleteFile(candidate);
	}

	function save():Void
	{
		var directory = Path.directory(filePath);
		if (directory != "." && !FileSystem.exists(directory))
			FileSystem.createDirectory(directory);
		var temporary = '$filePath.tmp';
		File.saveContent(temporary, Json.stringify(records.map((record) -> record.toDynamic()), null, "  "));

		var backup = '$filePath.previous';
		if (FileSystem.exists(backup))
			FileSystem.deleteFile(backup);
		if (FileSystem.exists(filePath))
			FileSystem.rename(filePath, backup);
		try
		{
			FileSystem.rename(temporary, filePath);
			if (FileSystem.exists(backup)) FileSystem.deleteFile(backup);
		}
		catch (error:Dynamic)
		{
			if (!FileSystem.exists(filePath) && FileSystem.exists(backup))
				FileSystem.rename(backup, filePath);
			throw error;
		}
	}

	static function normalizeAbsolute(path:String):String
		return Path.normalize(FileSystem.fullPath(path)).split("\\").join("/");
}
