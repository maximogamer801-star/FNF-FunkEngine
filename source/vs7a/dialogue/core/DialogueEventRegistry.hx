package vs7a.dialogue.core;

import vs7a.dialogue.data.DialogueEvent;

typedef DialogueEventHandler = (event:DialogueEvent, context:DialogueContext)->Void;

class DialogueEventRegistry {
	var handlers:Map<String, DialogueEventHandler> = new Map();

	public function new() {}

	public function register(id:String, handler:DialogueEventHandler):Void {
		if (id == null || !~/^[a-z][a-z0-9_.-]*$/.match(id) || handler == null)
			throw new haxe.Exception("Dialogue event registrations need a valid id and handler.");
		handlers.set(id, handler);
	}

	public function contains(id:String):Bool {
		return handlers.exists(id);
	}

	public function execute(events:Array<DialogueEvent>, context:DialogueContext):Void {
		if (events == null)
			return;
		for (event in events) {
			var handler = handlers.get(event.id);
			if (handler == null)
				throw new haxe.Exception('Dialogue event "${event.id}" is not registered.');
			handler(event, context);
			context.eventMemory.set(event.id, "true");
		}
	}
}
