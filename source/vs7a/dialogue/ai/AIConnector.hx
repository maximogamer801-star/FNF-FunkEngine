package vs7a.dialogue.ai;

typedef AITransport = (endpoint:String, apiKey:String, model:String, prompt:String, timeoutSeconds:Float,
	onData:String->Void, onError:String->Void)->Void;

class AIConnector {
	public var endpoint:String = "";
	public var apiKey:String = "";
	public var model:String = "";
	public var timeoutSeconds:Float = 15;
	public var transport:Null<AITransport>;

	public function new(?transport:AITransport) {
		this.transport = transport;
	}

	public function isConfigured():Bool {
		return endpoint != "" && model != "" && transport != null
			&& timeoutSeconds > 0 && timeoutSeconds <= 120;
	}

	public function request(prompt:String, onData:String->Void, onError:String->Void):Void {
		if (!isConfigured()) {
			onError("AI dialogue provider is not configured.");
			return;
		}

		var completed = false;
		var timeout = haxe.Timer.delay(function() {
			if (completed)
				return;
			completed = true;
			onError("AI dialogue request timed out.");
		}, Std.int(timeoutSeconds * 1000));

		try {
			transport(endpoint, apiKey, model, prompt, timeoutSeconds, function(response:String) {
				if (completed)
					return;
				completed = true;
				timeout.stop();
				onData(response);
			}, function(error:String) {
				if (completed)
					return;
				completed = true;
				timeout.stop();
				onError(error);
			});
		} catch (error:Dynamic) {
			if (completed)
				throw error;
			completed = true;
			timeout.stop();
			onError('AI transport failed: ${Std.string(error)}');
		}
	}
}
