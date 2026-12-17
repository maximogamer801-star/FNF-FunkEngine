package backend;

import system.assets.AssetPreloader;
import system.errors.DiagnosticManager;
import system.errors.ErrorDetector;
import system.errors.ErrorLogger;
import system.errors.Diagnostic.DiagnosticSeverity;
import system.memory.MemoryManager;

enum FunkEngineState
{
	UNINITIALIZED;
	INITIALIZED;
	SHUTDOWN;
	FAILED;
}

/**
 * Lifecycle coordinator for the Funk Engine infrastructure.
 */
class FunkEngine
{
	public static var state(default, null):FunkEngineState = UNINITIALIZED;
	public static var diagnostics(default, null):DiagnosticManager;
	public static var errorDetector(default, null):ErrorDetector;
	public static var errorLogger(default, null):ErrorLogger;
	public static var memory(default, null):MemoryManager;
	public static var assets(default, null):AssetPreloader;

	public static function initialize():Bool
	{
		if (state == INITIALIZED) return true;
		if (state == SHUTDOWN)
			throw new haxe.Exception("FunkEngine cannot be reinitialized after shutdown.");

		try
		{
			diagnostics = new DiagnosticManager();
			errorDetector = new ErrorDetector(diagnostics);
			errorLogger = new ErrorLogger();
			memory = new MemoryManager();
			assets = new AssetPreloader(diagnostics);

			for (message in FunkConfig.validate())
				errorDetector.invalidConfiguration(message);

			state = INITIALIZED;
			diagnostics.add(DiagnosticSeverity.INFO, "INITIALIZATION", "Infrastructure initialized.", "core");
			return true;
		}
		catch (error:Dynamic)
		{
			state = FAILED;
			if (diagnostics != null)
				diagnostics.add(DiagnosticSeverity.CRITICAL, "INITIALIZATION_FAILURE", Std.string(error), "core");
			throw error;
		}
	}

	public static function shutdown():Void
	{
		if (state != INITIALIZED) return;
		if (diagnosticsEnabled())
			diagnostics.add(DiagnosticSeverity.INFO, "SHUTDOWN", "Infrastructure shutdown requested.", "core");
		state = SHUTDOWN;
	}

	public static function writeDiagnosticReports():Array<String>
	{
		if (state != INITIALIZED || !FunkConfig.diagnosticsEnabled)
			return [];
		var current = diagnostics.all();
		return [errorLogger.writeText(current), errorLogger.writeJson(current)];
	}

	public static inline function version():String
		return FunkVersion.VERSION;

	static inline function diagnosticsEnabled():Bool
		return diagnostics != null && FunkConfig.diagnosticsEnabled;
}
