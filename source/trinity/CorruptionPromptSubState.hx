package trinity;

import backend.MusicBeatSubstate;
import backend.Paths;
import flixel.FlxG;
import flixel.FlxSprite;
import flixel.text.FlxText;
import flixel.util.FlxColor;
import flixel.util.FlxTimer;

class CorruptionPromptSubState extends MusicBeatSubstate
{
	private var onYesCallback:Void->Void;
	private var onNoCallback:Void->Void;

	private var selectedYes:Bool = true;
	private var lockedInput:Bool = false;

	private var yesBtnBg:FlxSprite;
	private var noBtnBg:FlxSprite;
	private var yesText:FlxText;
	private var noText:FlxText;
	private var bodyText:FlxText;
	private var titleText:FlxText;

	public function new(onYes:Void->Void, onNo:Void->Void)
	{
		super();
		this.onYesCallback = onYes;
		this.onNoCallback = onNo;
	}

	override function create():Void
	{
		super.create();

		var backdrop:FlxSprite = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, 0xCC000000);
		backdrop.scrollFactor.set();
		add(backdrop);

		var winW:Int = 660;
		var winH:Int = 340;
		var winX:Float = (FlxG.width - winW) / 2;
		var winY:Float = (FlxG.height - winH) / 2;

		var border:FlxSprite = new FlxSprite(winX - 4, winY - 4).makeGraphic(winW + 8, winH + 8, FlxColor.RED);
		border.scrollFactor.set();
		add(border);

		var windowBg:FlxSprite = new FlxSprite(winX, winY).makeGraphic(winW, winH, 0xFF14141E);
		windowBg.scrollFactor.set();
		add(windowBg);

		var titleBar:FlxSprite = new FlxSprite(winX, winY).makeGraphic(winW, 42, 0xFF7A0018);
		titleBar.scrollFactor.set();
		add(titleBar);

		titleText = new FlxText(winX + 16, winY + 10, winW - 32, "SISTEMA — ALERTA DE INTEGRIDAD", 20);
		titleText.setFormat(Paths.font("vcr.ttf"), 20, FlxColor.WHITE, LEFT);
		titleText.scrollFactor.set();
		add(titleText);

		bodyText = new FlxText(winX + 30, winY + 72, winW - 60,
			"Se ha detectado un archivo corrupto.\n\nArchivo: Amily.hx\n\n¿Deseas eliminarlo?",
			24
		);
		bodyText.setFormat(Paths.font("vcr.ttf"), 24, FlxColor.WHITE, CENTER);
		bodyText.scrollFactor.set();
		add(bodyText);

		var btnY:Float = winY + winH - 86;
		yesBtnBg = new FlxSprite(winX + 120, btnY).makeGraphic(160, 52, 0xFF28283C);
		yesBtnBg.scrollFactor.set();
		add(yesBtnBg);

		noBtnBg = new FlxSprite(winX + winW - 280, btnY).makeGraphic(160, 52, 0xFF28283C);
		noBtnBg.scrollFactor.set();
		add(noBtnBg);

		yesText = new FlxText(yesBtnBg.x, btnY + 12, 160, "Si", 24);
		yesText.setFormat(Paths.font("vcr.ttf"), 24, FlxColor.WHITE, CENTER);
		yesText.scrollFactor.set();
		add(yesText);

		noText = new FlxText(noBtnBg.x, btnY + 12, 160, "No", 24);
		noText.setFormat(Paths.font("vcr.ttf"), 24, FlxColor.WHITE, CENTER);
		noText.scrollFactor.set();
		add(noText);

		updateSelectionVisuals();
	}

	override function update(elapsed:Float):Void
	{
		super.update(elapsed);

		if (lockedInput)
			return;

		if (controls.UI_LEFT_P || controls.UI_RIGHT_P || controls.UI_UP_P || controls.UI_DOWN_P)
		{
			selectedYes = !selectedYes;
			FlxG.sound.play(Paths.sound('scrollMenu'), 0.5);
			updateSelectionVisuals();
		}

		if (controls.ACCEPT)
		{
			confirmSelection();
		}
	}

	private function updateSelectionVisuals():Void
	{
		yesBtnBg.color = selectedYes ? 0xFF00AA66 : 0xFF28283C;
		noBtnBg.color = !selectedYes ? 0xFFCC1133 : 0xFF28283C;
		yesText.color = selectedYes ? FlxColor.WHITE : 0xFFAAAAAA;
		noText.color = !selectedYes ? FlxColor.WHITE : 0xFFAAAAAA;
	}

	private function confirmSelection():Void
	{
		lockedInput = true;
		if (selectedYes)
		{
			TrinitySave.recordAmilyYes();
			FlxG.sound.play(Paths.sound('confirmMenu'), 0.8);
			bodyText.text = "Eliminando Amily.hx...\n\nCorrupted-File.hx ha sido montado.";
			bodyText.color = FlxColor.LIME;
			yesBtnBg.visible = noBtnBg.visible = yesText.visible = noText.visible = false;

			new FlxTimer().start(1.1, function(_)
			{
				close();
				if (onYesCallback != null)
					onYesCallback();
			});
		}
		else
		{
			TrinitySave.recordAmilyNo();
			FlxG.sound.play(Paths.sound('cancelMenu'), 0.9);
			titleText.text = "MAXIMO";
			bodyText.text = "Te lo mereces...";
			bodyText.color = FlxColor.RED;
			yesBtnBg.visible = noBtnBg.visible = yesText.visible = noText.visible = false;

			new FlxTimer().start(1.6, function(_)
			{
				close();
				if (onNoCallback != null)
					onNoCallback();
			});
		}
	}
}