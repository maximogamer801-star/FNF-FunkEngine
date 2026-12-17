package vs7a.dialogue.core;

import haxe.Json;

class DialogueContext {
	public var location:String = "";
	public var currentDialogue:String = "";
	public var currentCharacter:String = "";
	public var recentLines:Array<String> = [];
	public var worldFacts:Array<String> = [];
	public var sessionMemory:Map<String, String> = new Map();
	public var eventMemory:Map<String, String> = new Map();
	public var characterMemory:Map<String, String> = new Map();
	public var playerPreferences:Map<String, String> = new Map();
	public var persistenceEnabled:Bool = false;
	var memoryStore:Null<IDialogueMemoryStore>;

	public function new(?memoryStore:IDialogueMemoryStore, persist:Bool = false) {
		this.memoryStore = memoryStore;
		this.persistenceEnabled = persist;
	}

	public function rememberLine(speaker:String, text:String):Void {
		recentLines.push('$speaker: $text');
		while (recentLines.length > 20)
			recentLines.shift();
	}

	public function restoreMemory():Void {
		if (!persistenceEnabled)
			return;
		if (memoryStore == null)
			throw new haxe.Exception("Dialogue memory persistence is enabled without a memory store.");
		var raw = memoryStore.read();
		if (raw == null || raw == "")
			return;
		var data:Dynamic;
		try {
			data = Json.parse(raw);
		} catch (error:Dynamic) {
			throw new haxe.Exception('Could not parse saved dialogue memory: $error');
		}
		loadMap(Reflect.field(data, "sessionMemory"), sessionMemory);
		loadMap(Reflect.field(data, "eventMemory"), eventMemory);
		loadMap(Reflect.field(data, "characterMemory"), characterMemory);
		loadMap(Reflect.field(data, "playerPreferences"), playerPreferences);
	}

	public function persistMemory():Void {
		if (!persistenceEnabled)
			return;
		if (memoryStore == null)
			throw new haxe.Exception("Dialogue memory persistence is enabled without a memory store.");
		memoryStore.write(Json.stringify({
			sessionMemory: mapToObject(sessionMemory),
			eventMemory: mapToObject(eventMemory),
			characterMemory: mapToObject(characterMemory),
			playerPreferences: mapToObject(playerPreferences)
		}));
	}

	public function setMemory(scope:String, key:String, value:String):Void {
		if (key == null || key == "" || value == null)
			throw new haxe.Exception("Dialogue memory requires a key and value.");
		var target = switch (scope) {
			case "session": sessionMemory;
			case "event": eventMemory;
			case "character": characterMemory;
			case "preference": playerPreferences;
			default: throw new haxe.Exception('Unknown dialogue memory scope "$scope".');
		}
		target.set(key, value);
	}

	static function mapToObject(source:Map<String, String>):Dynamic {
		var result:Dynamic = {};
		for (key in source.keys())
			Reflect.setField(result, key, source.get(key));
		return result;
	}

	static function loadMap(source:Dynamic, target:Map<String, String>):Void {
		if (source == null)
			return;
		for (key in Reflect.fields(source)) {
			var value:Dynamic = Reflect.field(source, key);
			if (Std.isOfType(value, String) && key.length <= 128 && (cast value:String).length <= 1000)
				target.set(key, cast value);
		}
	}
}
