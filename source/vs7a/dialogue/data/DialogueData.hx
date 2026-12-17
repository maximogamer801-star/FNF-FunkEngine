package vs7a.dialogue.data;

import haxe.Json;

class DialogueData {
	public var id(default, null):String;
	public var presentation(default, null):String;
	public var lines(default, null):Array<DialogueLine>;

	public function new(id:String, presentation:String, lines:Array<DialogueLine>) {
		this.id = id;
		this.presentation = presentation;
		this.lines = lines;
	}

	public static function parse(raw:String):DialogueData {
		var root:Dynamic;
		try {
			root = Json.parse(raw);
		} catch (error:Dynamic) {
			throw new haxe.Exception('Invalid dialogue JSON: $error');
		}

		var id = requiredString(root, "id", 64);
		if (!~/^[a-zA-Z0-9_-]+$/.match(id))
			throw new haxe.Exception('Dialogue "$id" has an invalid id.');

		var presentation = optionalString(root, "presentation", "jrpg", 32);
		validatePresentation(presentation);

		var rawLines:Dynamic = Reflect.field(root, "lines");
		if (!Std.isOfType(rawLines, Array))
			throw new haxe.Exception('Dialogue "$id" must have a lines array.');
		var source:Array<Dynamic> = cast rawLines;
		if (source.length == 0 || source.length > 500)
			throw new haxe.Exception('Dialogue "$id" must contain between 1 and 500 lines.');

		var lines:Array<DialogueLine> = [];
		for (index in 0...source.length) {
			var rawLine = source[index];
			var speaker = requiredString(rawLine, "speaker", 64);
			var text = requiredString(rawLine, "text", 4000);
			var expression = optionalString(rawLine, "expression", "neutral", 64);
			var typingSpeed = optionalFloat(rawLine, "typingSpeed", 0.04);
			if (typingSpeed <= 0 || typingSpeed > 1)
				throw new haxe.Exception('Dialogue "$id" line $index has an invalid typingSpeed.');

			var typingSound = optionalString(rawLine, "typingSound", "", 256);
			var portrait = optionalString(rawLine, "portrait", "", 256);
			var background = optionalString(rawLine, "background", "", 256);
			var linePresentation = optionalString(rawLine, "presentation", "", 32);
			if (linePresentation != "")
				validatePresentation(linePresentation);

			var events = parseEvents(Reflect.field(rawLine, "events"), id, index);
			var choices = parseChoices(Reflect.field(rawLine, "choices"), id, index, source.length);
			var characters = parseCharacters(Reflect.field(rawLine, "characters"), id, index);
			var nextLine = optionalInt(rawLine, "nextLine", index + 1);
			validateNextLine(nextLine, source.length, id, index);
			if (choices.length > 0 && Reflect.hasField(rawLine, "nextLine"))
				throw new haxe.Exception('Dialogue "$id" line $index cannot have both choices and nextLine.');

			lines.push(new DialogueLine(speaker, text, expression, typingSpeed, typingSound, portrait,
				background, linePresentation, events, choices, characters, nextLine));
		}

		return new DialogueData(id, presentation, lines);
	}

	static function parseChoices(value:Dynamic, dialogueId:String, lineIndex:Int, lineCount:Int):Array<DialogueChoice> {
		if (value == null)
			return [];
		if (!Std.isOfType(value, Array))
			throw new haxe.Exception('Dialogue "$dialogueId" line $lineIndex choices must be an array.');

		var rawChoices:Array<Dynamic> = cast value;
		if (rawChoices.length == 0 || rawChoices.length > 8)
			throw new haxe.Exception('Dialogue "$dialogueId" line $lineIndex must have 1 to 8 choices.');

		var choices:Array<DialogueChoice> = [];
		for (choiceIndex in 0...rawChoices.length) {
			var rawChoice = rawChoices[choiceIndex];
			var choiceId = optionalString(rawChoice, "id", 'choice_$choiceIndex', 64);
			var text = requiredString(rawChoice, "text", 300);
			var nextLine = requiredInt(rawChoice, "nextLine");
			validateNextLine(nextLine, lineCount, dialogueId, lineIndex);
			choices.push(new DialogueChoice(choiceId, text, nextLine,
				parseEvents(Reflect.field(rawChoice, "events"), dialogueId, lineIndex)));
		}
		return choices;
	}

	static function parseEvents(value:Dynamic, dialogueId:String, lineIndex:Int):Array<DialogueEvent> {
		if (value == null)
			return [];
		if (!Std.isOfType(value, Array))
			throw new haxe.Exception('Dialogue "$dialogueId" line $lineIndex events must be an array.');

		var rawEvents:Array<Dynamic> = cast value;
		if (rawEvents.length > 16)
			throw new haxe.Exception('Dialogue "$dialogueId" line $lineIndex has too many events.');

		var events:Array<DialogueEvent> = [];
		for (rawEvent in rawEvents) {
			var eventId = requiredString(rawEvent, "id", 64);
			if (!~/^[a-z][a-z0-9_.-]*$/.match(eventId))
				throw new haxe.Exception('Dialogue "$dialogueId" contains an invalid event id.');

			var params = new Map<String, String>();
			var rawParams:Dynamic = Reflect.field(rawEvent, "params");
			if (rawParams != null) {
				var fields = Reflect.fields(rawParams);
				if (fields.length > 16)
					throw new haxe.Exception('Dialogue "$dialogueId" event "$eventId" has too many parameters.');
				for (field in fields) {
					var value:Dynamic = Reflect.field(rawParams, field);
					if (!Std.isOfType(value, String) || (cast value:String).length > 500)
						throw new haxe.Exception('Dialogue "$dialogueId" event "$eventId" has an invalid parameter.');
					params.set(field, cast value);
				}
			}
			events.push(new DialogueEvent(eventId, params));
		}
		return events;
	}

	static function parseCharacters(value:Dynamic, dialogueId:String, lineIndex:Int):Array<DialogueActor> {
		if (value == null)
			return [];
		if (!Std.isOfType(value, Array))
			throw new haxe.Exception('Dialogue "$dialogueId" line $lineIndex characters must be an array.');

		var rawCharacters:Array<Dynamic> = cast value;
		if (rawCharacters.length == 0 || rawCharacters.length > 8)
			throw new haxe.Exception('Dialogue "$dialogueId" line $lineIndex must have 1 to 8 scene characters.');

		var characters:Array<DialogueActor> = [];
		var seen = new Map<String, Bool>();
		for (rawCharacter in rawCharacters) {
			var character = requiredString(rawCharacter, "character", 64);
			if (seen.exists(character))
				throw new haxe.Exception('Dialogue "$dialogueId" line $lineIndex repeats character "$character".');
			seen.set(character, true);

			var expression = optionalString(rawCharacter, "expression", "neutral", 64);
			var portrait = optionalString(rawCharacter, "portrait", "", 256);
			var position = optionalString(rawCharacter, "position", "center", 16);
			if (position != "left" && position != "center" && position != "right")
				throw new haxe.Exception('Dialogue "$dialogueId" line $lineIndex has an invalid character position.');
			characters.push(new DialogueActor(character, expression, portrait, position));
		}
		return characters;
	}

	static function validateNextLine(nextLine:Int, lineCount:Int, dialogueId:String, lineIndex:Int):Void {
		if (nextLine < 0 || nextLine > lineCount)
			throw new haxe.Exception('Dialogue "$dialogueId" line $lineIndex points to an invalid nextLine.');
	}

	static function validatePresentation(value:String):Void {
		if (value != "jrpg" && value != "visual-novel")
			throw new haxe.Exception('Unsupported dialogue presentation "$value".');
	}

	static function requiredString(source:Dynamic, field:String, maxLength:Int):String {
		var value:Dynamic = source == null ? null : Reflect.field(source, field);
		if (!Std.isOfType(value, String) || (cast value:String).length == 0 || (cast value:String).length > maxLength)
			throw new haxe.Exception('Dialogue field "$field" must be a non-empty string of at most $maxLength characters.');
		return cast value;
	}

	static function optionalString(source:Dynamic, field:String, fallback:String, maxLength:Int):String {
		if (source == null || !Reflect.hasField(source, field) || Reflect.field(source, field) == null)
			return fallback;
		var value:Dynamic = Reflect.field(source, field);
		if (!Std.isOfType(value, String) || (cast value:String).length > maxLength)
			throw new haxe.Exception('Dialogue field "$field" must be a string of at most $maxLength characters.');
		return cast value;
	}

	static function optionalFloat(source:Dynamic, field:String, fallback:Float):Float {
		if (source == null || !Reflect.hasField(source, field))
			return fallback;
		var value:Float = cast Reflect.field(source, field);
		if (Math.isNaN(value) || !Math.isFinite(value))
			throw new haxe.Exception('Dialogue field "$field" must be a finite number.');
		return value;
	}

	static function optionalInt(source:Dynamic, field:String, fallback:Int):Int {
		if (source == null || !Reflect.hasField(source, field))
			return fallback;
		return requiredInt(source, field);
	}

	static function requiredInt(source:Dynamic, field:String):Int {
		var value:Dynamic = source == null ? null : Reflect.field(source, field);
		if (!Std.isOfType(value, Int))
			throw new haxe.Exception('Dialogue field "$field" must be an integer.');
		return cast value;
	}
}
