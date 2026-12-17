package vs7a.dialogue.data;

class DialogueActor {
	public var character(default, null):String;
	public var expression(default, null):String;
	public var portrait(default, null):String;
	public var position(default, null):String;

	public function new(character:String, expression:String, portrait:String, position:String) {
		this.character = character;
		this.expression = expression;
		this.portrait = portrait;
		this.position = position;
	}
}
