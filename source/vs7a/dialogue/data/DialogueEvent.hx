package vs7a.dialogue.data;

class DialogueEvent {
	public var id(default, null):String;
	public var params(default, null):Map<String, String>;

	public function new(id:String, ?params:Map<String, String>) {
		this.id = id;
		this.params = params == null ? new Map<String, String>() : params;
	}
}
