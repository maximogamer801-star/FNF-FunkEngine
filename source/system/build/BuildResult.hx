package system.build;

enum abstract BuildStatus(String) from String to String
{
	var STARTED = "STARTED";
	var SUCCEEDED = "SUCCEEDED";
	var FAILED = "FAILED";
	var CANCELLED = "CANCELLED";
	var START_FAILED = "START_FAILED";
}

/**
 * Persistable observation of one actual Haxe/Lime process run.
 */
class BuildResult
{
	public var id:String;
	public var engineVersion:String;
	public var target:String;
	public var startedAt:String;
	public var endedAt:String;
	public var durationMs:Float;
	public var exitCode:Null<Int>;
	public var status:BuildStatus;
	public var errorCount:Int;
	public var warningCount:Int;
	public var logPath:String;
	public var artifactVerified:Bool;

	public function new(
		id:String,
		engineVersion:String,
		target:String,
		startedAt:String,
		endedAt:String,
		durationMs:Float,
		exitCode:Null<Int>,
		status:BuildStatus,
		errorCount:Int,
		warningCount:Int,
		logPath:String,
		artifactVerified:Bool
	)
	{
		this.id = id;
		this.engineVersion = engineVersion;
		this.target = target;
		this.startedAt = startedAt;
		this.endedAt = endedAt;
		this.durationMs = durationMs;
		this.exitCode = exitCode;
		this.status = status;
		this.errorCount = errorCount;
		this.warningCount = warningCount;
		this.logPath = logPath;
		this.artifactVerified = artifactVerified;
	}

	public function toDynamic():Dynamic
	{
		return {
			id: id,
			engineVersion: engineVersion,
			target: target,
			startedAt: startedAt,
			endedAt: endedAt,
			durationMs: durationMs,
			exitCode: exitCode,
			status: status,
			errorCount: errorCount,
			warningCount: warningCount,
			logPath: logPath,
			artifactVerified: artifactVerified
		};
	}

	public static function fromDynamic(value:Dynamic):Null<BuildResult>
	{
		if (value == null || !Reflect.isObject(value)) return null;
		var id:Dynamic = Reflect.field(value, "id");
		var engineVersion:Dynamic = Reflect.field(value, "engineVersion");
		var target:Dynamic = Reflect.field(value, "target");
		var startedAt:Dynamic = Reflect.field(value, "startedAt");
		var endedAt:Dynamic = Reflect.field(value, "endedAt");
		var durationMs:Dynamic = Reflect.field(value, "durationMs");
		var status:Dynamic = Reflect.field(value, "status");
		var logPath:Dynamic = Reflect.field(value, "logPath");
		if (!Std.isOfType(id, String) || !Std.isOfType(engineVersion, String)
			|| !Std.isOfType(target, String) || !Std.isOfType(startedAt, String)
			|| !Std.isOfType(endedAt, String) || !Std.isOfType(logPath, String)
			|| !Std.isOfType(status, String))
			return null;

		var exit:Dynamic = Reflect.field(value, "exitCode");
		var errors:Dynamic = Reflect.field(value, "errorCount");
		var warnings:Dynamic = Reflect.field(value, "warningCount");
		var verified:Dynamic = Reflect.field(value, "artifactVerified");
		var parsedStatus:BuildStatus = cast status;
		if (parsedStatus != BuildStatus.STARTED && parsedStatus != BuildStatus.SUCCEEDED
			&& parsedStatus != BuildStatus.FAILED && parsedStatus != BuildStatus.CANCELLED
			&& parsedStatus != BuildStatus.START_FAILED)
			return null;
		return new BuildResult(
			id, engineVersion, target, startedAt, endedAt,
			Std.isOfType(durationMs, Float) || Std.isOfType(durationMs, Int) ? durationMs : 0,
			Std.isOfType(exit, Int) ? exit : null,
			parsedStatus,
			Std.isOfType(errors, Int) ? errors : 0,
			Std.isOfType(warnings, Int) ? warnings : 0,
			logPath,
			verified == true
		);
	}
}
