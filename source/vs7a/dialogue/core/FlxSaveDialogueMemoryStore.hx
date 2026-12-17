package vs7a.dialogue.core;

import flixel.util.FlxSave;

class FlxSaveDialogueMemoryStore implements IDialogueMemoryStore {
	var save:FlxSave;

	public function new(name:String = "vs7a_dialogue_memory_v1") {
		save = new FlxSave();
		if (!save.bind(name))
			throw new haxe.Exception('Could not open dialogue memory save "$name".');
	}

	public function read():Null<String> {
		return save.data.memory == null ? null : Std.string(save.data.memory);
	}

	public function write(value:String):Void {
		save.data.memory = value;
		if (!save.flush())
			throw new haxe.Exception("Could not persist dialogue memory.");
	}
}
