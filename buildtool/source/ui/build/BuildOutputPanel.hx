package ui.build;

import openfl.display.Sprite;
import openfl.text.TextField;
import openfl.text.TextFormat;

class BuildOutputPanel extends Sprite
{
	public final output:TextField;
	public final errors:TextField;

	public function new()
	{
		super();
		output = makePanel("COMPILER OUTPUT", 0xDCE5F2);
		output.x = 0;
		addChild(output);

		errors = makePanel("ERROR OUTPUT", 0xFFFF7B7B);
		errors.x = 508;
		addChild(errors);
	}

	public function append(text:String, isError:Bool):Void
	{
		var field = isError ? errors : output;
		field.appendText(text + "\n");
		field.scrollV = field.maxScrollV;
	}

	function makePanel(title:String, color:Int):TextField
	{
		var field = new TextField();
		field.defaultTextFormat = new TextFormat("_typewriter", 12, color);
		field.width = 492;
		field.height = 320;
		field.multiline = true;
		field.wordWrap = true;
		field.selectable = true;
		field.background = true;
		field.backgroundColor = 0x11151D;
		field.border = true;
		field.borderColor = 0x313B4B;
		field.text = title + "\n";
		return field;
	}
}
