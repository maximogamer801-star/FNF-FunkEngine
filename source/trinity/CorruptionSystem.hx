package trinity;

import flixel.FlxG;
import states.PlayState;

class CorruptionSystem
{
	private var playState:PlayState;
	public var overlay:FourthWallOverlay;
	private var promptTriggered:Bool = false;

	public function new(playState:PlayState)
	{
		this.playState = playState;
		this.overlay = new FourthWallOverlay();
		this.overlay.cameras = [playState.camOther];
		playState.add(this.overlay);
	}

	public function onSongCreate():Void
	{
		TrinitySave.init();
		if (PlayState.SONG != null && TrinitySave.isTrinitySong(PlayState.SONG.song))
		{
			if (TrinitySave.data.amilyDecision == TrinitySave.DECISION_YES)
			{
				VirtualFileSystem.applyAmilyReplacement();
				overlay.setWindowTitle("TRINITY VS 7°A — Corrupted-File.hx");
			}
		}
	}

	public function handleEvent(eventName:String, value1:String, value2:String):Bool
	{
		switch (eventName)
		{
			case 'Trinity Corruption Prompt':
				openCorruptionPrompt(value1);
				return true;

			case 'Trinity Fake Crash':
				var dur:Float = Std.parseFloat(value1);
				if (Math.isNaN(dur) || dur <= 0) dur = 2.4;
				overlay.triggerFakeCrash(dur, value2);
				return true;

			case 'Trinity Lucid Paradise':
				TrinitySave.markLucidParadiseReached();
				overlay.setDesktopIllusion(true);
				if (value1 != null && StringTools.trim(value1).length > 0)
					playState.triggerEvent('Change Character', 'dad', StringTools.trim(value1), backend.Conductor.songPosition);
				return true;

			case 'Trinity Glitch':
				var durG:Float = Std.parseFloat(value1);
				if (Math.isNaN(durG) || durG <= 0) durG = 0.14;
				overlay.pulseGlitch(durG);
				playState.camGame.shake(0.012, durG);
				return true;

			case 'Trinity Window Title':
				overlay.setWindowTitle(value1);
				return true;
		}
		return false;
	}

	private function openCorruptionPrompt(?rewriteCharName:String):Void
	{
		if (promptTriggered)
			return;
		promptTriggered = true;

		// Si el jugador ya acepto antes en esta partida persistente, mantener el reemplazo sin revertirlo
		if (TrinitySave.data.amilyDecision == TrinitySave.DECISION_YES)
		{
			applyRewriteTransition(rewriteCharName);
			return;
		}

		playState.paused = true;
		playState.persistentUpdate = false;
		playState.openSubState(new CorruptionPromptSubState(
			function()
			{
				applyRewriteTransition(rewriteCharName);
			},
			function()
			{
				forceDefeatAndLock();
			}
		));
	}

	private function applyRewriteTransition(?rewriteCharName:String):Void
	{
		var targetChar:String = (rewriteCharName != null && StringTools.trim(rewriteCharName).length > 0)
			? StringTools.trim(rewriteCharName)
			: 'maximo-rewrite';

		playState.triggerEvent('Change Character', 'dad', targetChar, backend.Conductor.songPosition);
		overlay.pulseGlitch(0.3);
	}

	private function forceDefeatAndLock():Void
	{
		playState.practiceMode = false;
		playState.health = 0;
		@:privateAccess
		playState.doDeathCheck(true);
	}

	public function cleanup():Void
	{
		if (overlay != null)
			overlay.restoreWindowTitle();
	}
}