package states;

import flixel.FlxG;
import flixel.FlxSubState;
import vs7a.SpeechBridge;
import vs7a.dialogue.ai.IDialogueProvider;
import vs7a.dialogue.ai.ScriptedDialogueProvider;
import vs7a.dialogue.audio.DialogueAudio;
import vs7a.dialogue.core.DialogueContext;
import vs7a.dialogue.core.DialogueEventRegistry;
import vs7a.dialogue.core.DialogueManager;
import vs7a.dialogue.core.FlxSaveDialogueMemoryStore;
import vs7a.dialogue.data.DialogueCharacterRegistry;
import vs7a.dialogue.ui.DialogueUIController;

class AlisonDialogueSubState extends FlxSubState {
	var dialogueId:String;
	var manager:DialogueManager;
	var ui:DialogueUIController;
	var audio:DialogueAudio;
	var selectedChoice:Int = 0;
	var elapsedTotal:Float = 0;
	var previousVisibleCharacters:Int = 0;
	var eventStatus:String = "";
	var onMessage:Null<String->Void>;
	var speechBridge:Null<SpeechBridge>;
	var onClosed:Null<Bool->Void>;
	var closeNotified:Bool = false;

	public function new(dialogueId:String = "alison_intro", ?onMessage:String->Void,
			?speechBridge:SpeechBridge, ?onClosed:Bool->Void) {
		super();
		this.dialogueId = dialogueId;
		this.onMessage = onMessage;
		this.speechBridge = speechBridge;
		this.onClosed = onClosed;
	}

	override public function create():Void {
		super.create();
		var characters = new DialogueCharacterRegistry();
		ui = new DialogueUIController(characters);
		add(ui);
		audio = new DialogueAudio();

		var context = new DialogueContext(new FlxSaveDialogueMemoryStore(), true);
		context.location = "Colegio del Alba";
		context.currentCharacter = "alison";
		context.worldFacts.push("VS 7°A ocurre en un colegio.");
		context.restoreMemory();

		var events = new DialogueEventRegistry();
		events.register("demo.notice", function(event, _context) {
			var message = event.params.get("message");
			eventStatus = message == null ? "Evento de demostración ejecutado." : message;
			ui.showStatus(eventStatus);
			if (onMessage != null)
				onMessage(eventStatus);
		});

		var provider:IDialogueProvider = new ScriptedDialogueProvider();
		manager = new DialogueManager(provider, context, events);
		manager.onLineChanged = function(line) {
			selectedChoice = 0;
			if (line.events.length == 0)
				eventStatus = "";
			ui.setPresentation(manager.presentation);
			ui.setLine(line);
			ui.setChoices(line.choices, selectedChoice);
			previousVisibleCharacters = 0;
			if (speechBridge != null) {
				speechBridge.stop();
				if (line.speaker == "alison")
					speechBridge.say(line.text);
			}
			var character = characters.get(line.speaker);
			if (character != null && character.voiceSound != "")
				audio.playTyping(character.voiceSound, elapsedTotal);
		};
		manager.onFinished = function() {
			ui.showStatus("Conversación terminada · Esc para volver al mapa");
			context.persistMemory();
		};
		manager.onError = function(message) {
			ui.showStatus("Error de diálogo: " + message);
			trace("Alison Dialogue: " + message);
		};
		manager.start(dialogueId);
	}

	override public function update(elapsed:Float):Void {
		super.update(elapsed);
		if (manager == null)
			return;
		elapsedTotal += elapsed;

		if (FlxG.keys.justPressed.ESCAPE) {
			manager.stop();
			if (speechBridge != null)
				speechBridge.stop();
			persistMemory();
			closeDialogue(false);
			return;
		}
		if (FlxG.keys.justPressed.P) {
			if (manager.isPaused) {
				manager.resume();
				speakRemainingText();
			} else {
				manager.pause();
				if (speechBridge != null)
					speechBridge.stop();
			}
		}

		var line = manager.currentLine;
		if (line != null && line.choices.length > 0 && !manager.isTyping) {
			if (FlxG.keys.justPressed.UP)
				selectedChoice = (selectedChoice + line.choices.length - 1) % line.choices.length;
			if (FlxG.keys.justPressed.DOWN)
				selectedChoice = (selectedChoice + 1) % line.choices.length;
			ui.setChoices(line.choices, selectedChoice);
		}

		if (FlxG.keys.justPressed.ENTER || FlxG.keys.justPressed.SPACE) {
			if (manager.isFinished) {
				if (speechBridge != null)
					speechBridge.stop();
				closeDialogue(true);
				return;
			}
			if (line != null && line.choices.length > 0 && !manager.isTyping)
				manager.choose(selectedChoice);
			else
				manager.advance();
		}

		manager.update(elapsed);
		line = manager.currentLine;
		if (line != null && manager.visibleCharacters > previousVisibleCharacters)
			audio.playTyping(line.typingSound, elapsedTotal);
		previousVisibleCharacters = manager.visibleCharacters;
		ui.setVisibleText(manager.visibleText);
		if (manager.isPaused)
			ui.showStatus("Pausa · P para continuar");
		else if (eventStatus != "")
			ui.showStatus(eventStatus);
		else if (manager.isTyping || (line != null && line.choices.length > 0))
			ui.showStatus(line != null && line.choices.length > 0 && !manager.isTyping
				? "↑/↓ elegir · Enter confirmar · Esc salir"
				: "Enter para completar texto · P pausar · Esc salir");
	}

	function persistMemory():Void {
		if (manager == null)
			return;
		try {
			manager.context.persistMemory();
		} catch (error:Dynamic) {
			ui.showStatus("No se pudo guardar la memoria: " + error);
			trace("Alison Dialogue memory: " + error);
		}
	}

	function speakRemainingText():Void {
		if (speechBridge == null || manager.currentLine == null)
			return;
		var remaining = manager.currentLine.text.substr(manager.visibleCharacters);
		if (remaining != "" && manager.currentLine.speaker == "alison")
			speechBridge.say(remaining);
	}

	function closeDialogue(completed:Bool):Void {
		if (closeNotified)
			return;
		closeNotified = true;
		close();
		if (onClosed != null)
			onClosed(completed);
	}

	override public function destroy():Void {
		if (manager != null)
			manager.stop();
		if (speechBridge != null)
			speechBridge.stop();
		super.destroy();
	}
}
