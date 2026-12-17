package vs7a.dialogue.data;

class DialogueLine {
	public var speaker(default, null):String;
	public var text(default, null):String;
	public var expression(default, null):String;
	public var typingSpeed(default, null):Float;
	public var typingSound(default, null):String;
	public var portrait(default, null):String;
	public var background(default, null):String;
	public var presentation(default, null):String;
	public var events(default, null):Array<DialogueEvent>;
	public var choices(default, null):Array<DialogueChoice>;
	public var characters(default, null):Array<DialogueActor>;
	public var nextLine(default, null):Int;

	public function new(speaker:String, text:String, expression:String, typingSpeed:Float,
			typingSound:String, portrait:String, background:String, presentation:String,
			events:Array<DialogueEvent>, choices:Array<DialogueChoice>, characters:Array<DialogueActor>,
			nextLine:Int) {
		this.speaker = speaker;
		this.text = text;
		this.expression = expression;
		this.typingSpeed = typingSpeed;
		this.typingSound = typingSound;
		this.portrait = portrait;
		this.background = background;
		this.presentation = presentation;
		this.events = events == null ? [] : events;
		this.choices = choices == null ? [] : choices;
		this.characters = characters == null ? [] : characters;
		this.nextLine = nextLine;
	}
}
