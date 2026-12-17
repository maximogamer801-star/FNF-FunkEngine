package system.errors;

enum abstract DiagnosticSeverity(String) from String to String
{
	var INFO = "INFO";
	var WARNING = "WARNING";
	var ERROR = "ERROR";
	var CRITICAL = "CRITICAL";
}

typedef Diagnostic =
{
	var id:String;
	var severity:DiagnosticSeverity;
	var category:String;
	var message:String;
	var timestamp:String;
	var ?filePath:String;
	var subsystem:String;
	var ?suggestedResolution:String;
	var repeatCount:Int;
}
