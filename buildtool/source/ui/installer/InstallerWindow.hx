package ui.installer;

import openfl.display.Shape;
import openfl.display.Sprite;
import openfl.events.Event;
import openfl.events.MouseEvent;
import openfl.text.TextField;
import openfl.text.TextFormat;
import installer.ReleaseCatalogClient;
import installer.ReleaseCatalog.InstallRelease;

#if (sys && target.threaded)
import sys.thread.Mutex;
import sys.thread.Thread;
#end

class InstallerWindow extends Sprite
{
	final statusText:TextField;
	final releaseText:TextField;
	final activityText:TextField;
	final refreshButton:Sprite;
	final nextButton:Sprite;
	var releases:Array<InstallRelease> = [];
	var selectedIndex = 0;
	var loading = false;
	var activity = "Ready. Release data is fetched from the public GitHub API.";

	#if (sys && target.threaded)
	final resultMutex:Mutex = new Mutex();
	var resultReady = false;
	var fetchedReleases:Array<InstallRelease>;
	var fetchError:String;
	#end

	public function new()
	{
		super();
		var background = new Shape();
		background.graphics.beginFill(0x0C1018);
		background.graphics.drawRect(0, 0, 900, 600);
		background.graphics.endFill();
		addChild(background);

		addChild(text("FUNK ENGINE INSTALLER", 26, 0x53E0D0, true, 32, 24, 820, 40));
		addChild(text("PUBLIC RELEASES  /  WINDOWS x64", 12, 0x8996A9, false, 34, 66, 600, 24));

		statusText = text("Checking is required to load stable releases.", 14, 0xDCE5F2, false, 34, 118, 820, 32);
		addChild(statusText);

		releaseText = text("No release selected.", 16, 0xE7ECF5, true, 34, 180, 820, 120);
		addChild(releaseText);

		refreshButton = button("CHECK FOR RELEASES", 34, 340, 210, 44, 0x176B66);
		refreshButton.addEventListener(MouseEvent.CLICK, checkReleases);
		addChild(refreshButton);
		nextButton = button("NEXT VERSION", 256, 340, 170, 44, 0x26374D);
		nextButton.addEventListener(MouseEvent.CLICK, selectNext);
		addChild(nextButton);
		activityText = text(activity, 12, 0xA8B5C7, false, 34, 410, 820, 120);
		activityText.multiline = true;
		activityText.wordWrap = true;
		addChild(activityText);

		addEventListener(Event.ENTER_FRAME, update);
		checkReleases(null);
	}

	function checkReleases(_:MouseEvent):Void
	{
		if (loading) return;
		#if (sys && target.threaded)
		loading = true;
		statusText.text = "Connecting to GitHub over HTTPS...";
		activity = "Querying the public repository's releases endpoint.";
		activityText.text = activity;
		Thread.create(() -> {
			var loaded:Array<InstallRelease> = null;
			var error:String = null;
			try
			{
				loaded = ReleaseCatalogClient.fetchStable();
			}
			catch (failure:Dynamic)
			{
				error = Std.string(failure);
			}
			resultMutex.acquire();
			fetchedReleases = loaded;
			fetchError = error;
			resultReady = true;
			resultMutex.release();
		});
		#else
		statusText.text = "This installer requires a threaded Windows desktop build.";
		activity = "No network request was started for this target.";
		activityText.text = activity;
		#end
	}

	function update(_:Event):Void
	{
		#if (sys && target.threaded)
		resultMutex.acquire();
		var ready = resultReady;
		var loaded = fetchedReleases;
		var error = fetchError;
		resultReady = false;
		resultMutex.release();
		if (!ready) return;

		loading = false;
		if (error != null)
		{
			statusText.text = "Release check failed. Retry when the connection is available.";
			activity = error;
			activityText.text = activity;
			return;
		}

		releases = loaded == null ? [] : loaded;
		selectedIndex = 0;
		if (releases.length == 0)
		{
			statusText.text = "No stable installable releases are published yet.";
			releaseText.text = "A stable release must include FunkEngine-source.zip with a SHA-256 digest.";
			activity = "No release was downloaded or installed.";
		}
		else
		{
			statusText.text = '${releases.length} stable release(s) with SHA-256 metadata found.';
			showSelectedRelease();
		}
		activityText.text = activity;
		#end
	}

	function selectNext(_:MouseEvent):Void
	{
		if (releases.length == 0) return;
		selectedIndex = (selectedIndex + 1) % releases.length;
		showSelectedRelease();
	}

	function showSelectedRelease():Void
	{
		var release = releases[selectedIndex];
		releaseText.text = '${release.name}\n${release.tag}\nPublished: ${release.publishedAt}\nSHA-256: ${release.sha256}';
		activity = "Release metadata is validated; the source archive has not been downloaded or verified yet.";
		activityText.text = activity;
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
