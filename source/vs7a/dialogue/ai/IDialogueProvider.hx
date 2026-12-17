package vs7a.dialogue.ai;

import vs7a.dialogue.core.DialogueContext;
import vs7a.dialogue.data.DialogueData;

interface IDialogueProvider {
	public function load(id:String, context:DialogueContext,
		onSuccess:DialogueData->Void, onError:String->Void):Void;
}
