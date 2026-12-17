package vs7a.dialogue.data;

class DialogueCharacterData {
	public var id(default, null):String;
	public var name(default, null):String;
	public var expressions(default, null):Array<String>;
	public var portraits(default, null):Map<String, String>;
	public var animationAtlas(default, null):String;
	public var animations(default, null):Map<String, String>;
	public var voiceSound(default, null):String;

	public function new(id:String, name:String, expressions:Array<String>,
			?portraits:Map<String, String>, ?voiceSound:String = "",
			?animationAtlas:String = "", ?animations:Map<String, String>) {
		this.id = id;
		this.name = name;
		this.expressions = expressions == null ? [] : expressions;
		this.portraits = portraits == null ? new Map<String, String>() : portraits;
		this.voiceSound = voiceSound;
		this.animationAtlas = animationAtlas == null ? "" : animationAtlas;
		this.animations = animations == null ? new Map<String, String>() : animations;
	}
}
