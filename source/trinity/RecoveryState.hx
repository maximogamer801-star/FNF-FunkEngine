package trinity;

import backend.MusicBeatState;
import backend.Paths;
import flixel.FlxG;
import flixel.FlxSprite;
import flixel.text.FlxText;
import flixel.util.FlxColor;
import states.FreeplayState;
import states.MainMenuState;
import trinity.VirtualFileSystem;

class RecoveryState extends MusicBeatState
{
	private var headerText:FlxText;
	private var logText:FlxText;
	private var promptText:FlxText;
	private var recovered:Bool = false;

	override function create():Void
	{
		super.create();

		TrinitySave.init();
		if (FlxG.sound.music != null)
			FlxG.sound.music.fadeOut(0.4, 0.2);

		var bg:FlxSprite = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, 0xFF09050B);
		add(bg);

		headerText = new FlxText(40, 40, FlxG.width - 80, "SISTEMA DE RECUPERACION — TRINITY VS 7°A", 30);
		headerText.setFormat(Paths.font("vcr.ttf"), 30, FlxColor.RED, LEFT);
		add(headerText);

		logText = new FlxText(40, 110, FlxG.width - 80, "", 20);
		logText.setFormat(Paths.font("vcr.ttf"), 20, FlxColor.WHITE, LEFT);
		add(logText);

		promptText = new FlxText(40, FlxG.height - 120, FlxG.width - 80,
			"[ENTER] Restablecer datos virtuales y desbloquear Trinity Encore\n[ESC / BACKSPACE] Volver al menu",
			22
		);
		promptText.setFormat(Paths.font("vcr.ttf"), 22, FlxColor.YELLOW, LEFT);
		add(promptText);

		refreshLog();
	}

	override function update(elapsed:Float):Void
	{
		super.update(elapsed);

		if (!recovered && controls.ACCEPT)
		{
			TrinitySave.recoverAll();
			recovered = true;
			FlxG.sound.play(Paths.sound('confirmMenu'));
			headerText.text = "RECUPERACION COMPLETADA";
			headerText.color = FlxColor.LIME;
			promptText.text = "Datos restaurados correctamente.\nPulsa [ENTER] o [ESC] para volver a Freeplay.";
			refreshLog();
		}
		else if (controls.BACK || (recovered && controls.ACCEPT))
		{
			FlxG.sound.play(Paths.sound('cancelMenu'));
			if (FlxG.sound.music != null)
				FlxG.sound.music.fadeIn(0.4, 0.2, 1.0);
			MusicBeatState.switchState(new FreeplayState());
		}
	}

	private function refreshLog():Void
	{
		var lines:Array<String> = [
			"Estado actual de la partida:",
			" - Decision previa sobre Amily.hx: " + TrinitySave.data.amilyDecision,
			" - Bloqueo de Trinity Encore: " + (TrinitySave.data.trinityLocked ? "ACTIVO" : "DESBLOQUEADO"),
			" - Corrupted-File.hx presente: " + (TrinitySave.data.corruptedFileExists ? "SI" : "NO"),
			"",
			"Nodos del sistema virtual:"
		];

		for (node in VirtualFileSystem.listFiles())
		{
			var tag:String = node.exists ? (node.corrupted ? "[CORRUPTO]" : "[OK]") : "[ELIMINADO]";
			lines.push("   " + node.path + "  " + tag);
		}

		logText.text = lines.join("\n");
	}
}