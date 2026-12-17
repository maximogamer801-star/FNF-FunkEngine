package ui.build;

import openfl.display.Shape;
import openfl.display.Sprite;
import openfl.text.TextField;
import openfl.text.TextFormat;

class BuildProgress extends Sprite
{
	final label:TextField;
	final indicator:Shape;
	var running:Bool = false;

	public function new()
	{
		super();
		graphics.beginFill(0x171C28);
		graphics.drawRoundRect(0, 0, 720, 58, 8);
		graphics.endFill();

		indicator = new Shape();
		addChild(indicator);
		label = new TextField();
		label.defaultTextFormat = new TextFormat("_sans", 15, 0xE7ECF5, true);
		label.x = 18;
		label.y = 18;
		label.width = 680;
		label.height = 24;
		label.selectable = false;
		addChild(label);
		setStatus("READY");
	}

	public function setStatus(status:String):Void
	{
		if (status == "PROCESS STARTED") running = true;
		else if (StringTools.startsWith(status, "PROCESS FINISHED") || status == "PROCESS START FAILED") running = false;
		label.text = running
			? (status == "CANCELLATION REQUESTED"
				? "CANCELLATION REQUESTED — waiting for process exit"
				: "COMPILING — progress is reported by compiler output only")
			: status;
		indicator.graphics.clear();
		if (running)
		{
			indicator.graphics.beginFill(0x45D7C8);
			indicator.graphics.drawRect(0, 55, 720, 3);
			indicator.graphics.endFill();
		}
	}
}
