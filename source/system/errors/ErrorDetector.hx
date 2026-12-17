package system.errors;

import system.errors.Diagnostic.DiagnosticSeverity;
import system.errors.Diagnostic.Diagnostic;

/**
 * Converts observed engine failures and validation results into diagnostics.
 */
class ErrorDetector
{
	final manager:DiagnosticManager;

	public function new(manager:DiagnosticManager)
	{
		this.manager = manager;
	}

	public function missingAsset(path:String, ?subsystem:String = "assets"):Diagnostic
		return manager.add(DiagnosticSeverity.WARNING, "MISSING_ASSET", 'Asset is unavailable: $path', subsystem, path,
			"Check the asset path, selected mod, and Project.xml asset declarations.");

	public function invalidReference(reference:String, ?filePath:String):Diagnostic
		return manager.add(DiagnosticSeverity.ERROR, "INVALID_REFERENCE", 'Invalid reference: $reference', "validation", filePath);

	public function invalidConfiguration(message:String, ?filePath:String):Diagnostic
		return manager.add(DiagnosticSeverity.ERROR, "INVALID_CONFIGURATION", message, "configuration", filePath,
			"Review the configuration value and use a supported default.");

	public function invalidModMetadata(path:String, message:String):Diagnostic
		return manager.add(DiagnosticSeverity.WARNING, "INVALID_MOD_METADATA", message, "mods", path,
			"Review the mod's pack.json fields and correct malformed metadata.");

	public function duplicateIdentifier(identifier:String, subsystem:String):Diagnostic
		return manager.add(DiagnosticSeverity.WARNING, "DUPLICATE_IDENTIFIER",
			'Duplicate identifier: $identifier', subsystem);

	public function missingDependency(dependency:String, subsystem:String):Diagnostic
		return manager.add(DiagnosticSeverity.ERROR, "MISSING_DEPENDENCY",
			'Required dependency is unavailable: $dependency', subsystem);

	public function unsupportedFormat(path:String, format:String, subsystem:String):Diagnostic
		return manager.add(DiagnosticSeverity.WARNING, "UNSUPPORTED_FORMAT",
			'Unsupported format "$format" for $path', subsystem, path);

	public function subsystemFailure(subsystem:String, message:String, ?filePath:String):Diagnostic
		return manager.add(DiagnosticSeverity.ERROR, "SUBSYSTEM_FAILURE", message, subsystem, filePath);

	public function scriptFailure(scriptPath:String, message:String, ?isLua:Bool = false):Diagnostic
		return manager.add(DiagnosticSeverity.ERROR, isLua ? "LUA_SCRIPT_ERROR" : "HSCRIPT_ERROR", message,
			isLua ? "lua" : "hscript", scriptPath,
			"Review the script error location and compatibility with the current engine API.");

	public function validateFile(path:String, exists:Bool, subsystem:String):Bool
	{
		if (exists) return true;
		missingAsset(path, subsystem);
		return false;
	}
}
