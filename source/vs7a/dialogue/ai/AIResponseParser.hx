package vs7a.dialogue.ai;

import vs7a.dialogue.core.DialogueEventRegistry;
import vs7a.dialogue.data.DialogueData;

class AIResponseParser {
	public static function parse(raw:String, requestedId:String, events:DialogueEventRegistry):DialogueData {
		var dialogue = DialogueData.parse(raw);
		if (dialogue.id != requestedId)
			throw new haxe.Exception("AI response used an unexpected dialogue id.");
		for (line in dialogue.lines) {
			validateEvents(line.events, events);
			for (choice in line.choices)
				validateEvents(choice.events, events);
		}
		return dialogue;
	}

	static function validateEvents(list, registry:DialogueEventRegistry):Void {
		for (event in list) {
			if (!registry.contains(event.id))
				throw new haxe.Exception('AI requested an unapproved event "${event.id}".');
		}
	}
}
