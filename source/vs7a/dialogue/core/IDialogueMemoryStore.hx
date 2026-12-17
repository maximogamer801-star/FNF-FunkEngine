package vs7a.dialogue.core;

interface IDialogueMemoryStore {
	public function read():Null<String>;
	public function write(value:String):Void;
}
