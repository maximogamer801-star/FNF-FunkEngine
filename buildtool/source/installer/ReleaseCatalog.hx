package installer;

import haxe.Json;

typedef InstallRelease =
{
	var tag:String;
	var name:String;
	var publishedAt:String;
	var sourceUrl:String;
	var sha256:String;
}

class ReleaseCatalog
{
	public static inline var SOURCE_ASSET:String = "FunkEngine-source.zip";
	public static inline var OWNER:String = "maximogamer801-star";
	public static inline var REPOSITORY:String = "FNF-FunkEngine";

	static final stableVersion = ~/^v?\d+\.\d+(?:\.\d+)?$/;
	static final digestPattern = ~/^sha256:([0-9a-fA-F]{64})$/;

	public static function parse(response:String):Array<InstallRelease>
	{
		var decoded:Dynamic = Json.parse(response);
		if (!Std.isOfType(decoded, Array))
			throw new haxe.Exception("GitHub releases response must be an array.");

		var candidates:Array<InstallRelease> = [];
		for (entry in (cast decoded:Array<Dynamic>))
		{
			if (entry == null || Reflect.field(entry, "draft") == true || Reflect.field(entry, "prerelease") == true)
				continue;

			var tag:Dynamic = Reflect.field(entry, "tag_name");
			var name:Dynamic = Reflect.field(entry, "name");
			var publishedAt:Dynamic = Reflect.field(entry, "published_at");
			if (!Std.isOfType(tag, String) || !stableVersion.match(tag))
				continue;

			var assets:Dynamic = Reflect.field(entry, "assets");
			if (!Std.isOfType(assets, Array))
				continue;

			for (asset in (cast assets:Array<Dynamic>))
			{
				if (asset == null || Reflect.field(asset, "name") != SOURCE_ASSET)
					continue;
				var url:Dynamic = Reflect.field(asset, "browser_download_url");
				var digest:Dynamic = Reflect.field(asset, "digest");
				if (!Std.isOfType(url, String) || !Std.isOfType(digest, String)
					|| !isAllowedAssetUrl(url, tag) || !digestPattern.match(digest))
					break;

				candidates.push({
					tag: tag,
					name: Std.isOfType(name, String) && name != "" ? name : tag,
					publishedAt: Std.isOfType(publishedAt, String) ? publishedAt : "",
					sourceUrl: url,
					sha256: digestPattern.matched(1).toLowerCase()
				});
				break;
			}
		}

		candidates.sort((left, right) -> Reflect.compare(right.publishedAt, left.publishedAt));
		return candidates;
	}

	static function isAllowedAssetUrl(url:String, tag:String):Bool
	{
		var expected = 'https://github.com/$OWNER/$REPOSITORY/releases/download/$tag/$SOURCE_ASSET';
		return url == expected;
	}
}
