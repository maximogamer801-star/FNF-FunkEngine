package trinity;

import backend.Paths;
import flixel.FlxG;
import flixel.FlxSprite;
import flixel.group.FlxSpriteGroup;
import flixel.text.FlxText;
import flixel.util.FlxColor;
import flixel.util.FlxTimer;
import lime.app.Application;

/**
 * Capa visual segura dentro del propio juego para simular glitches, falso crash
 * e invasion visual de escritorio sin tocar procesos ni archivos del sistema operativo.
 */
class FourthWallOverlay extends FlxSpriteGroup
{
	private var originalWindowTitle:String = "";
	private var crashBackdrop:FlxSprite;
	private var crashBox:FlxSprite;
	private var crashText:FlxText;
	private var glitchBar:FlxSprite;
	private var desktopFrame:FlxSprite;
	private var desktopBanner:FlxText;
	private var crashTimer:FlxTimer;
	private var glitchTimer:FlxTimer;

	public function new()
	{
		super();
		scrollFactor.set();

		#if desktop
		if (Application.current != null && Application.current.window != null)
			originalWindowTitle = Application.current.window.title;
		#end

		desktopFrame = new FlxSprite().makeGraphic(FlxG.width, 34, 0xDD11000A);
		desktopFrame.visible = false;
		add(desktopFrame);

		desktopBanner = new FlxText(14, 7, FlxG.width - 28, "TRINITY_VS_7A // IN A LUCID PARADISE — MAXIMO TIENE EL CONTROL", 16);
		desktopBanner.setFormat(Paths.font("vcr.ttf"), 16, FlxColor.RED, LEFT);
		desktopBanner.visible = false;
		add(desktopBanner);

		glitchBar = new FlxSprite(0, 0).makeGraphic(FlxG.width, 28, FlxColor.MAGENTA);
		glitchBar.alpha = 0.45;
		glitchBar.visible = false;
		add(glitchBar);

		crashBackdrop = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, FlxColor.BLACK);
		crashBackdrop.visible = false;
		add(crashBackdrop);

		crashBox = new FlxSprite((FlxG.width - 620) / 2, (FlxG.height - 220) / 2).makeGraphic(620, 220, 0xFF1A1A22);
		crashBox.visible = false;
		add(crashBox);

		crashText = new FlxText(crashBox.x + 24, crashBox.y + 42, 572,
			"TrinityVS7A.exe ha dejado de responder.\n\n[MAXIMO]: No cierres la ventana.\nAun no hemos terminado.",
			22
		);
		crashText.setFormat(Paths.font("vcr.ttf"), 22, FlxColor.WHITE, CENTER);
		crashText.visible = false;
		add(crashText);
	}

	public function pulseGlitch(durationSec:Float = 0.12):Void
	{
		if (glitchTimer != null)
			glitchTimer.cancel();

		glitchBar.y = FlxG.random.float(0, FlxG.height - 40);
		glitchBar.color = FlxG.random.bool(50) ? FlxColor.RED : FlxColor.CYAN;
		glitchBar.visible = true;

		glitchTimer = new FlxTimer().start(durationSec, function(_)
		{
			glitchBar.visible = false;
		});
	}

	public function triggerFakeCrash(durationSec:Float = 2.4, ?customMsg:String):Void
	{
		if (crashTimer != null)
			crashTimer.cancel();

		if (customMsg != null && customMsg.length > 0)
			crashText.text = customMsg;

		crashBackdrop.visible = true;
		crashBox.visible = true;
		crashText.visible = true;
		setWindowTitle("TrinityVS7A.exe (No responde)");

		crashTimer = new FlxTimer().start(durationSec, function(_)
		{
			crashBackdrop.visible = false;
			crashBox.visible = false;
			crashText.visible = false;
			setWindowTitle("TRINITY VS 7°A — Corrupted-File.hx");
		});
	}

	public function setDesktopIllusion(active:Bool):Void
	{
		desktopFrame.visible = active;
		desktopBanner.visible = active;
		if (active)
			setWindowTitle("In a Lucid Paradise — Maximo");
	}

	public function setWindowTitle(title:String):Void
	{
		#if desktop
		if (Application.current != null && Application.current.window != null && title != null && title.length > 0)
			Application.current.window.title = title;
		#end
	}

	public function restoreWindowTitle():Void
	{
		#if desktop
		if (Application.current != null && Application.current.window != null && originalWindowTitle.length > 0)
			Application.current.window.title = originalWindowTitle;
		#end
	}

	override public function destroy():Void
	{
		if (crashTimer != null) crashTimer.cancel();
		if (glitchTimer != null) glitchTimer.cancel();
		restoreWindowTitle();
		super.destroy();
	}
}