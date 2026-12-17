package vs7a.dialogue.ai;

import vs7a.dialogue.core.DialogueContext;
import vs7a.dialogue.data.DialogueData;
import vs7a.dialogue.data.DialogueDatabase;

class ScriptedDialogueProvider implements IDialogueProvider {
	public function new() {}

	public function load(id:String, context:DialogueContext,
			onSuccess:DialogueData->Void, onError:String->Void):Void {
		try {
			onSuccess(DialogueDatabase.load(id));
		} catch (error:Dynamic) {
			onError(Std.string(error));
		}
	}
}
