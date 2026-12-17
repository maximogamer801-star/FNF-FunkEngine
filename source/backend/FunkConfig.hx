package backend;

/**
 * Runtime switches for the 0.51 infrastructure.
 */
class FunkConfig
{
	public static var diagnosticsEnabled:Bool = true;
	public static var diagnosticsDirectory:String = "logs";
	public static var maxDiagnosticHistory:Int = 500;
	public static var maxDiagnosticReports:Int = 40;
	public static var diagnosticRepeatWindowMs:Int = 5000;
	public static var maxBuildHistory:Int = 100;
	public static var maxBuildLogBytes:Int = 5 * 1024 * 1024;
	public static var preloadEnabled:Bool = true;

	public static function validate():Array<String>
	{
		var errors:Array<String> = [];
		if (diagnosticsDirectory == null || StringTools.trim(diagnosticsDirectory).length == 0)
			errors.push("diagnosticsDirectory must not be empty.");
		if (maxDiagnosticHistory < 1)
			errors.push("maxDiagnosticHistory must be greater than zero.");
		if (maxDiagnosticReports < 2)
			errors.push("maxDiagnosticReports must be at least two.");
		if (diagnosticRepeatWindowMs < 0)
			errors.push("diagnosticRepeatWindowMs must not be negative.");
		if (maxBuildHistory < 1)
			errors.push("maxBuildHistory must be greater than zero.");
		if (maxBuildLogBytes < 1024)
			errors.push("maxBuildLogBytes must be at least 1024 bytes.");
		return errors;
	}
}
