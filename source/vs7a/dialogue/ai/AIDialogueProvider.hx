package vs7a.dialogue.ai;

import haxe.Json;
import vs7a.dialogue.core.DialogueContext;
import vs7a.dialogue.core.DialogueEventRegistry;
import vs7a.dialogue.data.DialogueData;

class AIDialogueProvider implements IDialogueProvider {
	var connector:AIConnector;
	var offline:IDialogueProvider;
	var events:DialogueEventRegistry;

	public function new(connector:AIConnector, offline:IDialogueProvider, events:DialogueEventRegistry) {
		if (connector == null || offline == null || events == null)
			throw new haxe.Exception("AI dialogue requires a connector, offline provider and event registry.");
		this.connector = connector;
		this.offline = offline;
		this.events = events;
	}

	public function load(id:String, context:DialogueContext,
			onSuccess:DialogueData->Void, onError:String->Void):Void {
		if (!connector.isConfigured()) {
			offline.load(id, context, onSuccess, onError);
			return;
		}

		var prompt:String;
		try {
			prompt = buildPrompt(id, context);
		} catch (error:Dynamic) {
			fallback(id, context, 'Could not build AI dialogue context: $error', onSuccess, onError);
			return;
		}
		var completed = false;
		connector.request(prompt, function(raw:String) {
			if (completed)
				return;
			completed = true;
			try {
				onSuccess(AIResponseParser.parse(raw, id, events));
			} catch (error:Dynamic) {
				fallback(id, context, 'Invalid AI response: $error', onSuccess, onError);
			}
		}, function(error:String) {
			if (completed)
				return;
			completed = true;
			fallback(id, context, 'AI request failed: $error', onSuccess, onError);
		});
	}

	function fallback(id:String, context:DialogueContext, reason:String,
			onSuccess:DialogueData->Void, onError:String->Void):Void {
		trace(reason);
		offline.load(id, context, onSuccess, function(offlineError:String) {
			onError('$reason Offline fallback failed: $offlineError');
		});
	}

	static function buildPrompt(id:String, context:DialogueContext):String {
		var facts = limited(context.worldFacts, 8, 240);
		var history = limited(context.recentLines, 12, 240);
		var payload = {
			dialogueId: id,
			currentCharacter: trim(context.currentCharacter, 64),
			location: trim(context.location, 160),
			recentLines: history,
			worldFacts: facts,
			events: limited(mapPairs(context.eventMemory), 12, 160),
			characterMemory: limited(mapPairs(context.characterMemory), 12, 160),
			playerPreferences: limited(mapPairs(context.playerPreferences), 12, 160),
			instructions: "Return only a JSON dialogue document with id, presentation, and lines. Use only approved event ids. Never return code."
		};
		var result = Json.stringify(payload);
		if (result.length > 6000)
			throw new haxe.Exception("Dialogue AI context exceeded its safe size limit.");
		return result;
	}

	static function mapPairs(map:Map<String, String>):Array<String> {
		var values:Array<String> = [];
		for (key in map.keys())
			values.push('$key: ${map.get(key)}');
		return values;
	}

	static function limited(values:Array<String>, maxItems:Int, maxLength:Int):Array<String> {
		var result:Array<String> = [];
		if (values == null)
			return result;
		var start = Std.int(Math.max(0, values.length - maxItems));
		for (index in start...values.length)
			result.push(trim(values[index], maxLength));
		return result;
	}

	static function trim(value:String, maxLength:Int):String {
		if (value == null)
			return "";
		return value.length <= maxLength ? value : value.substr(0, maxLength);
	}
}
