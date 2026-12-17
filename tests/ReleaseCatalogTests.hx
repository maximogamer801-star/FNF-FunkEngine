import haxe.Json;
import installer.ReleaseCatalog;

class ReleaseCatalogTests
{
	public static function main():Void
	{
		run();
		trace("Release catalog tests passed.");
	}

	public static function run():Void
	{
		var digest = [for (_ in 0...64) "a"].join("");
		var response = Json.stringify([
			{
				tag_name: "v1.2.0",
				name: "Funk Engine 1.2.0",
				published_at: "2026-12-17T00:00:00Z",
				draft: false,
				prerelease: false,
				assets: [{
					name: ReleaseCatalog.SOURCE_ASSET,
					browser_download_url: 'https://github.com/${ReleaseCatalog.OWNER}/${ReleaseCatalog.REPOSITORY}/releases/download/v1.2.0/${ReleaseCatalog.SOURCE_ASSET}',
					digest: 'sha256:$digest'
				}]
			},
			{
				tag_name: "v1.3.0-rc.1",
				draft: false,
				prerelease: true,
				assets: []
			},
			{
				tag_name: "v1.1.0",
				draft: false,
				prerelease: false,
				assets: [{
					name: ReleaseCatalog.SOURCE_ASSET,
					browser_download_url: "https://example.com/installer.zip",
					digest: 'sha256:$digest'
				}]
			}
		]);

		var releases = ReleaseCatalog.parse(response);
		assert(releases.length == 1, "Catalog included a prerelease or untrusted asset URL.");
		assert(releases[0].tag == "v1.2.0", "Catalog returned the wrong stable release.");
		assert(releases[0].sha256 == digest, "Catalog did not normalize the SHA-256 digest.");

		var missingDigest = Json.stringify([{
			tag_name: "v1.0.0",
			draft: false,
			prerelease: false,
			assets: [{
				name: ReleaseCatalog.SOURCE_ASSET,
				browser_download_url: 'https://github.com/${ReleaseCatalog.OWNER}/${ReleaseCatalog.REPOSITORY}/releases/download/v1.0.0/${ReleaseCatalog.SOURCE_ASSET}'
			}]
		}]);
		assert(ReleaseCatalog.parse(missingDigest).length == 0, "Catalog accepted an asset without an integrity digest.");
	}

	static function assert(condition:Bool, message:String):Void
	{
		if (!condition) throw new haxe.Exception(message);
	}
}
