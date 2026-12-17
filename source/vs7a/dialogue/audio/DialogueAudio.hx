package vs7a.dialogue.audio;

import backend.Paths;
import flixel.FlxG;
import openfl.utils.AssetType;

class DialogueAudio {
	public var volume:Float = 0.35;
	var lastSoundTime:Float = -1;

	public function new() {}

	public function playTyping(soundKey:String, elapsedTime:Float):Void {
		if (soundKey == null || soundKey == "" || elapsedTime - lastSoundTime < 0.045)
			return;
		if (!Paths.fileExists(soundKey, AssetType.SOUND))
			return;
		lastSoundTime = elapsedTime;
		FlxG.sound.play(Paths.sound(soundKey), Math.max(0, Math.min(1, volume)));
	}
}
