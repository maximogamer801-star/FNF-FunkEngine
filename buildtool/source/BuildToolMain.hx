import openfl.Lib;
import openfl.display.Sprite;

class BuildToolMain extends Sprite
{
	public static function main():Void
	{
		Lib.current.addChild(new BuildToolMain());
	}

	public function new()
	{
		super();
		addChild(new ui.installer.InstallerWindow());
	}
}
