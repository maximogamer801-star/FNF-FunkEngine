package vs7a.dialogue.core;

import vs7a.dialogue.ai.IDialogueProvider;
import vs7a.dialogue.data.DialogueData;
import vs7a.dialogue.data.DialogueLine;

class DialogueManager {
	public var context(default, null):DialogueContext;
	public var events(default, null):DialogueEventRegistry;
	public var data(default, null):Null<DialogueData>;
	public var currentLine(default, null):Null<DialogueLine>;
	public var currentLineIndex(default, null):Int = -1;
	public var visibleCharacters(default, null):Int = 0;
	public var visibleText(get, never):String;
	public var presentation(default, null):String = "jrpg";
	public var isLoading(default, null):Bool = false;
	public var isActive(default, null):Bool = false;
	public var isPaused(default, null):Bool = false;
	public var isTyping(default, null):Bool = false;
	public var isFinished(default, null):Bool = false;
	public var onLineChanged:Null<DialogueLine->Void>;
	public var onFinished:Null<Void->Void>;
	public var onError:Null<String->Void>;

	var provider:IDialogueProvider;
	var generation:Int = 0;
	var typingElapsed:Float = 0;

	public function new(provider:IDialogueProvider, context:DialogueContext,
			?events:DialogueEventRegistry) {
		if (provider == null || context == null)
			throw new haxe.Exception("DialogueManager requires a provider and context.");
		this.provider = provider;
		this.context = context;
		this.events = events == null ? new DialogueEventRegistry() : events;
	}

	public function start(id:String):Void {
		stop();
		generation++;
		var requestGeneration = generation;
		isLoading = true;
		context.currentDialogue = id;
		provider.load(id, context, function(dialogue:DialogueData) {
			if (requestGeneration != generation)
				return;
			isLoading = false;
			data = dialogue;
			presentation = dialogue.presentation;
			isActive = true;
			showLine(0);
		}, function(error:String) {
			if (requestGeneration != generation)
				return;
			isLoading = false;
			isActive = false;
			if (onError != null)
				onError(error);
		});
	}

	public function update(elapsed:Float):Void {
		if (!isActive || isPaused || !isTyping || currentLine == null)
			return;
		typingElapsed += Math.max(0, elapsed);
		while (typingElapsed >= currentLine.typingSpeed && isTyping) {
			typingElapsed -= currentLine.typingSpeed;
			visibleCharacters++;
			if (visibleCharacters >= currentLine.text.length) {
				visibleCharacters = currentLine.text.length;
				isTyping = false;
			}
		}
	}

	public function advance():Void {
		if (!isActive || isPaused || currentLine == null)
			return;
		if (isTyping) {
			visibleCharacters = currentLine.text.length;
			isTyping = false;
			return;
		}
		if (currentLine.choices.length > 0)
			return;
		showLine(currentLine.nextLine);
	}

	public function choose(choiceIndex:Int):Void {
		if (!isActive || isPaused || currentLine == null || isTyping
				|| choiceIndex < 0 || choiceIndex >= currentLine.choices.length)
			return;
		var choice = currentLine.choices[choiceIndex];
		try {
			events.execute(choice.events, context);
			context.rememberLine("Jugador", choice.text);
			showLine(choice.nextLine);
		} catch (error:Dynamic) {
			fail(Std.string(error));
		}
	}

	public function skip():Void {
		if (isActive && isTyping && currentLine != null) {
			visibleCharacters = currentLine.text.length;
			isTyping = false;
		}
	}

	public function pause():Void {
		if (isActive)
			isPaused = true;
	}

	public function resume():Void {
		isPaused = false;
	}

	public function stop():Void {
		generation++;
		isLoading = false;
		isActive = false;
		isPaused = false;
		isTyping = false;
		isFinished = false;
		data = null;
		currentLine = null;
		currentLineIndex = -1;
		visibleCharacters = 0;
	}

	function showLine(index:Int):Void {
		if (data == null)
			return;
		if (index >= data.lines.length) {
			finish();
			return;
		}
		if (index < 0) {
			fail("Dialogue attempted to jump to an invalid line.");
			return;
		}

		currentLineIndex = index;
		currentLine = data.lines[index];
		if (currentLine.presentation != "")
			presentation = currentLine.presentation;
		context.currentCharacter = currentLine.speaker;
		visibleCharacters = 0;
		typingElapsed = 0;
		isTyping = currentLine.text.length > 0;
		context.rememberLine(currentLine.speaker, currentLine.text);

		try {
			events.execute(currentLine.events, context);
			if (onLineChanged != null)
				onLineChanged(currentLine);
		} catch (error:Dynamic) {
			fail(Std.string(error));
		}
	}

	function finish():Void {
		isActive = false;
		isFinished = true;
		isTyping = false;
		if (onFinished != null)
			onFinished();
	}

	function fail(message:String):Void {
		isActive = false;
		isTyping = false;
		if (onError != null)
			onError(message);
	}

	function get_visibleText():String {
		if (currentLine == null)
			return "";
		return currentLine.text.substr(0, visibleCharacters);
	}
}
