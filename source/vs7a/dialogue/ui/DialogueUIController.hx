package vs7a.dialogue.ui;

import flixel.FlxG;
import flixel.FlxSprite;
import flixel.group.FlxSpriteGroup;
import flixel.text.FlxText;
import flixel.text.FlxText.FlxTextBorderStyle;
import flixel.util.FlxColor;
import openfl.utils.AssetType;
import vs7a.dialogue.data.DialogueActor;
import vs7a.dialogue.data.DialogueCharacterRegistry;
import vs7a.dialogue.data.DialogueChoice;
import vs7a.dialogue.data.DialogueLine;

class DialogueUIController extends FlxSpriteGroup {
	var shade:FlxSprite;
	var panel:FlxSprite;
	var speakerText:FlxText;
	var expressionText:FlxText;
	var bodyText:FlxText;
	var statusText:FlxText;
	var choiceTexts:Array<FlxText> = [];
	var portrait:DialoguePortrait;
	var scenePortraits:Array<DialoguePortrait> = [];
	var characters:DialogueCharacterRegistry;
	var visualNovel:Bool = false;

	public function new(characters:DialogueCharacterRegistry) {
		super();
		this.characters = characters;
		scrollFactor.set(0, 0);

		shade = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, FlxColor.BLACK);
		shade.alpha = 0.32;
		shade.scrollFactor.set();
		add(shade);

		panel = new FlxSprite().makeGraphic(1, 1, 0xFF202638);
		panel.alpha = 0.96;
		panel.scrollFactor.set();
		add(panel);

		portrait = new DialoguePortrait(0, 0);
		portrait.scrollFactor.set();
		add(portrait);

		speakerText = new FlxText(0, 0, 500, "", 24);
		speakerText.setFormat(null, 24, FlxColor.WHITE, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		speakerText.scrollFactor.set();
		add(speakerText);

		expressionText = new FlxText(0, 0, 400, "", 14);
		expressionText.setFormat(null, 14, 0xFFB8C6E5, LEFT);
		expressionText.scrollFactor.set();
		add(expressionText);

		bodyText = new FlxText(0, 0, 900, "", 22);
		bodyText.setFormat(null, 22, FlxColor.WHITE, LEFT);
		bodyText.scrollFactor.set();
		add(bodyText);

		statusText = new FlxText(0, 0, FlxG.width - 80, "", 16);
		statusText.setFormat(null, 16, 0xFFFFD37A, CENTER);
		statusText.scrollFactor.set();
		add(statusText);

		for (index in 0...3) {
			var choice = new FlxText(0, 0, 900, "", 18);
			choice.setFormat(null, 18, FlxColor.WHITE, LEFT);
			choice.scrollFactor.set();
			choice.visible = false;
			choiceTexts.push(choice);
			add(choice);
		}
		setPresentation("jrpg");
	}

	public function setPresentation(value:String):Void {
		visualNovel = value == "visual-novel";
		shade.alpha = visualNovel ? 0.58 : 0.32;
		panel.x = visualNovel ? 64 : 48;
		panel.y = visualNovel ? FlxG.height - 288 : FlxG.height - 238;
		panel.scale.set(FlxG.width - panel.x * 2, visualNovel ? 250 : 208);
		panel.updateHitbox();
		if (visualNovel) {
			panel.color = 0xFF191724;
			speakerText.x = 100;
			speakerText.y = panel.y + 16;
			expressionText.x = 100;
			expressionText.y = panel.y + 49;
			bodyText.x = 100;
			bodyText.y = panel.y + 76;
			bodyText.fieldWidth = FlxG.width - 210;
			statusText.y = panel.y - 30;
			portrait.x = FlxG.width - 360;
			portrait.y = FlxG.height - 570;
		} else {
			panel.color = 0xFF202638;
			speakerText.x = 82;
			speakerText.y = panel.y + 14;
			expressionText.x = 82;
			expressionText.y = panel.y + 48;
			bodyText.x = 82;
			bodyText.y = panel.y + 76;
			bodyText.fieldWidth = FlxG.width - 164;
			statusText.y = panel.y - 28;
			portrait.x = FlxG.width - 350;
			portrait.y = FlxG.height - 570;
		}
		layoutChoices();
	}

	public function setLine(line:DialogueLine):Void {
		if (line == null)
			return;
		speakerText.text = characters.displayName(line.speaker);
		expressionText.text = line.expression == "" ? "" : '[' + line.expression + ']';
		bodyText.text = "";
		var character = characters.get(line.speaker);
		portrait.showCharacter(character, line.expression, line.portrait);
		for (scenePortrait in scenePortraits)
			scenePortrait.visible = false;
		if (visualNovel && line.characters.length > 0) {
			portrait.visible = false;
			for (index in 0...line.characters.length)
				showSceneCharacter(line.characters[index], index);
		}
		if (line.background != "" && Paths.fileExists(line.background, AssetType.IMAGE)) {
			shade.loadGraphic(Paths.image(line.background));
			shade.setGraphicSize(FlxG.width, FlxG.height);
			shade.updateHitbox();
			shade.alpha = visualNovel ? 0.55 : 0.3;
		} else {
			shade.makeGraphic(FlxG.width, FlxG.height, FlxColor.BLACK);
			shade.alpha = visualNovel ? 0.58 : 0.32;
		}
	}

	function showSceneCharacter(actor:DialogueActor, index:Int):Void {
		if (index >= scenePortraits.length) {
			var scenePortrait = new DialoguePortrait(0, 0);
			scenePortrait.scrollFactor.set();
			scenePortraits.push(scenePortrait);
			add(scenePortrait);
		}
		var scenePortrait = scenePortraits[index];
		scenePortrait.showCharacter(characters.get(actor.character), actor.expression, actor.portrait);
		if (!scenePortrait.visible)
			return;

		var centerX = switch (actor.position) {
			case "left": FlxG.width * 0.18;
			case "right": FlxG.width * 0.82;
			default: FlxG.width * 0.5;
		}
		scenePortrait.x = centerX - scenePortrait.width * 0.5;
		scenePortrait.y = FlxG.height - 570;
	}

	public function setVisibleText(value:String):Void {
		bodyText.text = value == null ? "" : value;
	}

	public function setChoices(choices:Array<DialogueChoice>, selected:Int):Void {
		var currentChoices = choices == null ? [] : choices;
		for (index in 0...choiceTexts.length) {
			var field = choiceTexts[index];
			if (index >= currentChoices.length) {
				field.visible = false;
				continue;
			}
			field.visible = true;
			field.text = (index == selected ? "> " : "  ") + (index + 1) + ". " + currentChoices[index].text;
			field.color = index == selected ? 0xFFFFD37A : FlxColor.WHITE;
		}
		layoutChoices();
	}

	public function showStatus(message:String):Void {
		statusText.text = message == null ? "" : message;
	}

	function layoutChoices():Void {
		for (index in 0...choiceTexts.length) {
			var field = choiceTexts[index];
			field.x = visualNovel ? 100 : 82;
			field.y = panel.y + (visualNovel ? 156 : 130) + index * 27;
			field.fieldWidth = FlxG.width - 164;
		}
	}
}
