package trinity;

typedef VirtualFileRecord =
{
	var path:String;
	var name:String;
	var contentPreview:String;
	var corrupted:Bool;
	var exists:Bool;
	var locked:Bool;
}

class VirtualFileNode
{
	public var path:String;
	public var name:String;
	public var contentPreview:String;
	public var corrupted:Bool;
	public var exists:Bool;
	public var locked:Bool;

	public function new(path:String, name:String, contentPreview:String, corrupted:Bool = false, exists:Bool = true, locked:Bool = false)
	{
		this.path = path;
		this.name = name;
		this.contentPreview = contentPreview;
		this.corrupted = corrupted;
		this.exists = exists;
		this.locked = locked;
	}

	public function toRecord():VirtualFileRecord
	{
		return {
			path: path,
			name: name,
			contentPreview: contentPreview,
			corrupted: corrupted,
			exists: exists,
			locked: locked
		};
	}

	public static function fromRecord(record:VirtualFileRecord):VirtualFileNode
	{
		return new VirtualFileNode(
			record.path,
			record.name,
			record.contentPreview,
			record.corrupted,
			record.exists,
			record.locked
		);
	}
}

/**
 * Sistema de archivos virtual completamente aislado del sistema operativo.
 * Nunca utiliza sys.FileSystem ni elimina archivos reales del proyecto o del usuario.
 */
class VirtualFileSystem
{
	public static inline var AMILY_PATH:String = "source/characters/Amily.hx";
	public static inline var CORRUPTED_PATH:String = "source/characters/Corrupted-File.hx";

	private static var files:Map<String, VirtualFileNode> = new Map<String, VirtualFileNode>();
	private static var initialized:Bool = false;

	public static function initDefault():Void
	{
		files.clear();

		register(new VirtualFileNode(AMILY_PATH, "Amily.hx", "class Amily extends Character { /* 7°A */ }", false, true, false));
		register(new VirtualFileNode(CORRUPTED_PATH, "Corrupted-File.hx", "0x00 // ANOMALIA - MAXIMO", true, false, true));
		register(new VirtualFileNode("source/characters/Maximo.hx", "Maximo.hx", "class Maximo extends Character { }", false, true, true));
		register(new VirtualFileNode("source/characters/Rayen.hx", "Rayen.hx", "class Rayen extends Character { }", false, true, false));
		register(new VirtualFileNode("source/characters/Belen.hx", "Belen.hx", "class Belen extends Character { }", false, true, false));
		register(new VirtualFileNode("source/characters/Valentina.hx", "Valentina.hx", "class Valentina extends Character { }", false, true, false));
		register(new VirtualFileNode("source/characters/Sebastian.hx", "Sebastian.hx", "class Sebastian extends Character { }", false, true, false));
		register(new VirtualFileNode("source/characters/Arturo.hx", "Arturo.hx", "class Arturo extends Character { }", false, true, false));

		initialized = true;
	}

	private static function ensureInit():Void
	{
		if (!initialized)
			initDefault();
	}

	public static function register(node:VirtualFileNode):Void
	{
		files.set(node.path, node);
	}

	public static function exists(path:String):Bool
	{
		ensureInit();
		var node:VirtualFileNode = files.get(path);
		return node != null && node.exists;
	}

	public static function getFile(path:String):Null<VirtualFileNode>
	{
		ensureInit();
		return files.get(path);
	}

	public static function listFiles(?dirPrefix:String):Array<VirtualFileNode>
	{
		ensureInit();
		var result:Array<VirtualFileNode> = [];
		for (node in files)
		{
			if (dirPrefix == null || StringTools.startsWith(node.path, dirPrefix))
				result.push(node);
		}
		result.sort(function(a:VirtualFileNode, b:VirtualFileNode):Int
		{
			return Reflect.compare(a.path, b.path);
		});
		return result;
	}

	public static function corruptFile(path:String):Bool
	{
		ensureInit();
		var node:VirtualFileNode = files.get(path);
		if (node == null || !node.exists)
			return false;
		node.corrupted = true;
		return true;
	}

	public static function deleteVirtualFile(path:String):Bool
	{
		ensureInit();
		var node:VirtualFileNode = files.get(path);
		if (node == null || !node.exists || node.locked)
			return false;
		node.exists = false;
		return true;
	}

	public static function restoreVirtualFile(path:String, corrupted:Bool = false):Bool
	{
		ensureInit();
		var node:VirtualFileNode = files.get(path);
		if (node == null)
			return false;
		node.exists = true;
		node.corrupted = corrupted;
		return true;
	}

	public static function applyAmilyReplacement():Void
	{
		corruptFile(AMILY_PATH);
		deleteVirtualFile(AMILY_PATH);
		restoreVirtualFile(CORRUPTED_PATH, true);
	}

	public static function exportSnapshot():Array<VirtualFileRecord>
	{
		ensureInit();
		var snapshot:Array<VirtualFileRecord> = [];
		for (node in files)
			snapshot.push(node.toRecord());
		return snapshot;
	}

	public static function importSnapshot(snapshot:Null<Array<VirtualFileRecord>>):Void
	{
		initDefault();
		if (snapshot == null)
			return;
		for (record in snapshot)
		{
			if (record != null && record.path != null)
				files.set(record.path, VirtualFileNode.fromRecord(record));
		}
	}

	public static function resetToDefault():Void
	{
		initDefault();
	}
}