package vs7a.dialogue.data;

class DialogueChoice {
	public var id(default, null):String;
	public var text(default, null):String;
	public var nextLine(default, null):Int;
	public var events(default, null):Array<DialogueEvent>;

	public function new(id:String, text:String, nextLine:Int, ?events:Array<DialogueEvent>) {
		this.id = id;
		this.text = text;
		this.nextLine = nextLine;
		this.events = events == null ? [] : events;
	}
}
