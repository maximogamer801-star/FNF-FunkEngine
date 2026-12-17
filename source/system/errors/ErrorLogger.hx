package system.errors;

import backend.FunkConfig;
import backend.FunkVersion;
import haxe.Json;
import system.errors.Diagnostic.Diagnostic;
import sys.FileSystem;
import sys.io.File;

/**
 * Writes sanitized, timestamped diagnostic reports under the configured logs directory.
 */
class ErrorLogger
{
	final directory:String;

	public function new(?directory:String)
	{
		this.directory = directory == null ? FunkConfig.diagnosticsDirectory : directory;
	}

	public function writeText(diagnostics:Array<Diagnostic>):String
	{
		var path = reportPath("txt");
		ensureDirectory();
		File.saveContent(path, renderText(diagnostics));
		return path;
	}

	public function writeJson(diagnostics:Array<Diagnostic>):String
	{
		var path = reportPath("json");
		ensureDirectory();
		var report = {
			title: "FUNK ENGINE DIAGNOSTICS",
			version: FunkVersion.VERSION,
			releaseName: FunkVersion.RELEASE_NAME,
			generatedAt: Date.now().toString(),
			totalDiagnostics: diagnostics.length,
			diagnostics: diagnostics.map(sanitizeDiagnostic)
		};
		File.saveContent(path, Json.stringify(report, null, "  "));
		return path;
	}

	public static function sanitize(value:String):String
	{
		if (value == null) return "";
		var sanitized = value;
		sanitized = ~/((?:password|token|secret|api[_-]?key)\s*[:=]\s*)[^\s,;]+/ig.replace(sanitized, "$1[REDACTED]");
		sanitized = ~/(https?:\/\/)[^\/@\s:]+:[^\/@\s]+@/ig.replace(sanitized, "$1[REDACTED]@");
		return sanitized;
	}

	function renderText(diagnostics:Array<Diagnostic>):String
	{
		var lines:Array<String> = [
			"FUNK ENGINE DIAGNOSTICS",
			'Version: ${FunkVersion.VERSION}',
			'Generated: ${Date.now().toString()}',
			""
		];
		for (diagnostic in diagnostics)
		{
			var location = diagnostic.filePath == null ? "" : ' (${sanitize(diagnostic.filePath)})';
			lines.push('[${diagnostic.severity}] ${sanitize(diagnostic.category)} / ${sanitize(diagnostic.subsystem)}: ${sanitize(diagnostic.message)}$location');
			if (diagnostic.repeatCount > 1)
				lines.push('Repeated: ${diagnostic.repeatCount} times');
			if (diagnostic.suggestedResolution != null)
				lines.push('Suggested resolution: ${sanitize(diagnostic.suggestedResolution)}');
		}
		lines.push("");
		lines.push('REPORT');
		lines.push('Total diagnostics: ${diagnostics.length}');
		return lines.join("\n") + "\n";
	}

	function sanitizeDiagnostic(diagnostic:Diagnostic):Dynamic
	{
		return {
			id: diagnostic.id,
			severity: diagnostic.severity,
			category: sanitize(diagnostic.category),
			message: sanitize(diagnostic.message),
			timestamp: diagnostic.timestamp,
			filePath: diagnostic.filePath == null ? null : sanitize(diagnostic.filePath),
			subsystem: sanitize(diagnostic.subsystem),
			suggestedResolution: diagnostic.suggestedResolution == null ? null : sanitize(diagnostic.suggestedResolution),
			repeatCount: diagnostic.repeatCount
		};
	}

	function reportPath(extension:String):String
	{
		var stamp = Date.now().toString().split(" ").join("_").split(":").join("-");
		return '$directory/funk-diagnostics-$stamp.$extension';
	}

	function ensureDirectory():Void
	{
		if (!FileSystem.exists(directory))
		{
			FileSystem.createDirectory(directory);
			return;
		}

		var reports = FileSystem.readDirectory(directory)
			.filter((name) -> StringTools.startsWith(name, "funk-diagnostics-")
				&& (StringTools.endsWith(name, ".txt") || StringTools.endsWith(name, ".json")));
		reports.sort(Reflect.compare);
		while (reports.length >= FunkConfig.maxDiagnosticReports)
		{
			var oldest = reports.shift();
			FileSystem.deleteFile('$directory/$oldest');
		}
	}
}
