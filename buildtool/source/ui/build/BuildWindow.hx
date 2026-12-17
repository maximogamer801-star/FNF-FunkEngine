package ui.build;

import haxe.io.Path;
import lime.app.Application;
import openfl.display.Shape;
import openfl.display.Sprite;
import openfl.events.Event;
import openfl.events.MouseEvent;
import openfl.text.TextField;
import openfl.text.TextFormat;
import system.build.BuildManager.BuildEvent;
import system.build.BuildManager;
import system.build.BuildResult;

#if (sys && target.threaded)
import sys.io.Process;
#end

class BuildWindow extends Sprite
{
	final projectRoot:String;
	final manager:BuildManager;
	final progress:BuildProgress;
	final panels:BuildOutputPanel;
	final historyText:TextField;
	final diagnosticText:TextField;
	final startButton:Sprite;
	final cancelButton:Sprite;

	public function new(projectRoot:String)
	{
		super();
		this.projectRoot = Path.normalize(projectRoot);
		manager = new BuildManager(this.projectRoot);

		var background = new Shape();
		background.graphics.beginFill(0x0C1018);
		background.graphics.drawRect(0, 0, 1100, 720);
		background.graphics.endFill();
		addChild(background);

		var title = text("FUNK ENGINE 0.51  /  BUILD STATION", 28, 0x53E0D0, true, 28, 20, 800, 42);
		addChild(title);
		addChild(text("HAXE  •  HAXEFLIXEL  •  OPENFL  •  LIME", 12, 0x8996A9, false, 31, 62, 600, 22));

		progress = new BuildProgress();
		progress.x = 28;
		progress.y = 98;
		addChild(progress);

		startButton = button("BUILD WINDOWS x64", 28, 170, 190, 42, 0x176B66);
		startButton.addEventListener(MouseEvent.CLICK, startBuild);
		addChild(startButton);
		cancelButton = button("CANCEL BUILD", 230, 170, 150, 42, 0x782E3A);
		cancelButton.addEventListener(MouseEvent.CLICK, cancelBuild);
		addChild(cancelButton);
		var logsButton = button("OPEN LOGS", 392, 170, 120, 42, 0x26374D);
		logsButton.addEventListener(MouseEvent.CLICK, openLogs);
		addChild(logsButton);

		panels = new BuildOutputPanel();
		panels.x = 28;
		panels.y = 230;
		addChild(panels);

		historyText = text("BUILD HISTORY", 12, 0xC6D1E0, true, 28, 572, 650, 122);
		addChild(historyText);
		diagnosticText = text("", 12, 0x8996A9, false, 720, 574, 350, 118);
		addChild(diagnosticText);
		refreshHistory();
		refreshDiagnostics();
		addEventListener(Event.ENTER_FRAME, update);
		Application.current.onExit.add(onExit);
	}

	function startBuild(_:MouseEvent):Void
	{
		panels.output.text = "COMPILER OUTPUT\n";
		panels.errors.text = "ERROR OUTPUT\n";
		try
		{
			manager.start("windows");
			progress.setStatus("PROCESS STARTED");
		}
		catch (error:Dynamic)
		{
			progress.setStatus("PROCESS START FAILED");
			panels.append(Std.string(error), true);
		}
	}

	function cancelBuild(_:MouseEvent):Void
	{
		if (manager.cancel())
			progress.setStatus("CANCELLATION REQUESTED");
	}

	function openLogs(_:MouseEvent):Void
	{
		var path = Path.join([projectRoot, "logs", "builds"]);
		#if windows
		#if (sys && target.threaded)
		var explorer = new Process("explorer.exe", [path]);
		explorer.close();
		#else
		panels.append("Opening logs requires the native Windows build target.", true);
		#end
		#else
		panels.append('Log directory: $path', false);
		#end
	}

	function update(_:Event):Void
	{
		for (event in manager.pollEvents())
			showEvent(event);
		if (!manager.isRunning)
			refreshHistory();
		refreshDiagnostics();
	}

	function showEvent(event:BuildEvent):Void
	{
		progress.setStatus(event.type);
		if (event.type == "PROCESS FINISHED" && event.result != null)
		{
			progress.setStatus('PROCESS FINISHED — ${event.result.status} (exit ${event.result.exitCode})');
			panels.append(event.text, event.isError);
			panels.append('Duration: ${event.result.durationMs} ms', false);
			panels.append('Artifact verified: ${event.result.artifactVerified}', false);
		}
		else if (event.type == "PROCESS STARTED")
			panels.append(event.text, false);
		else
			panels.append(event.text, event.isError);
	}

	function refreshHistory():Void
	{
		var lines:Array<String> = ["RECENT BUILDS"];
		var entries = manager.historyEntries();
		var start = Std.int(Math.max(0, entries.length - 6));
		for (i in start...entries.length)
		{
			var item:BuildResult = entries[i];
			lines.push('${item.startedAt}  ${item.target}  ${item.status}  exit=${item.exitCode}  ${item.durationMs}ms');
		}
		historyText.text = lines.join("\n");
	}

	function refreshDiagnostics():Void
	{
		var count = backend.FunkEngine.diagnostics == null ? 0 : backend.FunkEngine.diagnostics.all().length;
		var entries = manager.historyEntries();
		var latest = entries.length == 0 ? null : entries[entries.length - 1];
		var buildSummary = latest == null
			? "No completed build observed."
			: 'Latest: ${latest.errorCount} errors / ${latest.warningCount} warnings; artifact verified: ${latest.artifactVerified}';
		diagnosticText.text = 'DIAGNOSTICS\nEngine diagnostics: $count\n$buildSummary\nCompiler progress is not estimated.';
	}

	function onExit(_:Int):Void
	{
		if (manager.isRunning)
			manager.cancelAndWait();
		backend.FunkEngine.writeDiagnosticReports();
		backend.FunkEngine.shutdown();
	}

	function text(value:String, size:Int, color:Int, bold:Bool, x:Float, y:Float, width:Float, height:Float):TextField
	{
		var field = new TextField();
		field.defaultTextFormat = new TextFormat("_sans", size, color, bold);
		field.text = value;
		field.x = x;
		field.y = y;
		field.width = width;
		field.height = height;
		field.selectable = false;
		return field;
	}

	function button(label:String, x:Float, y:Float, width:Float, height:Float, color:Int):Sprite
	{
		var item = new Sprite();
		item.x = x;
		item.y = y;
		item.buttonMode = true;
		item.graphics.beginFill(color);
		item.graphics.drawRoundRect(0, 0, width, height, 7);
		item.graphics.endFill();
		item.addChild(text(label, 12, 0xFFFFFF, true, 10, 13, width - 18, 22));
		return item;
	}
}
