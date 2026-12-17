package vs7a.dialogue.data;

class DialogueCharacterRegistry {
	var characters:Map<String, DialogueCharacterData> = new Map();

	public function new() {
		register(new DialogueCharacterData("alison", "Alison", ["happy", "curious", "wink", "neutral"]));
	}

	public function register(character:DialogueCharacterData):Void {
		if (character == null || character.id == null || !~/^[a-zA-Z0-9_-]{1,64}$/.match(character.id))
			throw new haxe.Exception("A dialogue character needs a valid id.");
		characters.set(character.id, character);
	}

	public function get(id:String):Null<DialogueCharacterData> {
		return id == null ? null : characters.get(id);
	}

	public function displayName(id:String):String {
		var character = get(id);
		return character == null ? id : character.name;
	}
}
