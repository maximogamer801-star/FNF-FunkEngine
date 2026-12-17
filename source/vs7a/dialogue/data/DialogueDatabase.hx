package vs7a.dialogue.data;

import backend.Paths;

class DialogueDatabase {
	public static function load(id:String):DialogueData {
		if (id == null || !~/^[a-zA-Z0-9_-]{1,64}$/.match(id))
			throw new haxe.Exception("Invalid dialogue asset id.");

		var raw = Paths.getTextFromFile('data/vs7a/$id.json');
		if (raw == null)
			throw new haxe.Exception('Dialogue asset "data/vs7a/$id.json" was not found.');
		var dialogue = DialogueData.parse(raw);
		if (dialogue.id != id)
			throw new haxe.Exception('Dialogue asset id "$id" does not match "${dialogue.id}".');
		return dialogue;
	}
}
