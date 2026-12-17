# Error Detector API

Use the coordinator's `diagnostics`, `errorDetector`, and `errorLogger` after `FunkEngine.initialize()`.

```haxe
FunkEngine.errorDetector.missingAsset("assets/shared/images/example.png");
var errors = FunkEngine.diagnostics.all(system.errors.Diagnostic.DiagnosticSeverity.ERROR);
var reports = FunkEngine.writeDiagnosticReports();
```

`DiagnosticSeverity` values are `INFO`, `WARNING`, `ERROR`, and `CRITICAL`. Categories currently include missing assets, invalid references/configuration/mod metadata, duplicate identifiers, missing dependencies, unsupported formats, script errors, subsystem failures, initialization, and shutdown.

Reports are timestamped TXT and JSON files in `logs/`. Repeated identical diagnostics within the configured window are coalesced and counted; history and report count are bounded. Common credential-like key/value fields and URL user-info are redacted before export. Consumers should still avoid putting secrets into messages.
