package vs7a.dialogue.ui;

import backend.Paths;
import flixel.FlxG;
import flixel.FlxSprite;
import openfl.utils.AssetType;
import vs7a.dialogue.data.DialogueCharacterData;

class DialoguePortrait extends FlxSprite {
	public function new(x:Float, y:Float) {
		super(x, y);
		visible = false;
	}

	public function showCharacter(character:Null<DialogueCharacterData>, expression:String,
			fallbackPortrait:String = ""):Void {
		if (character != null && character.animationAtlas != "" && character.animations.exists(expression)
				&& Paths.fileExists(character.animationAtlas, AssetType.IMAGE)) {
			frames = Paths.getSparrowAtlas(character.animationAtlas);
			animation.addByPrefix(expression, character.animations.get(expression), 24, true);
			animation.play(expression, true);
			setGraphicSize(Std.int(Math.min(300, FlxG.width * 0.28)));
			updateHitbox();
			visible = true;
			return;
		}
		var path = fallbackPortrait;
		if (path == "" && character != null && character.portraits.exists(expression))
			path = character.portraits.get(expression);
		if (path == "" || !Paths.fileExists(path, AssetType.IMAGE)) {
			visible = false;
			return;
		}
		loadGraphic(Paths.image(path));
		setGraphicSize(Std.int(Math.min(300, FlxG.width * 0.28)));
		updateHitbox();
		visible = true;
	}
}
