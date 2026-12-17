package installer;

import haxe.Http;
import installer.ReleaseCatalog.InstallRelease;

class ReleaseCatalogClient
{
	public static inline var API_URL:String = "https://api.github.com/repos/maximogamer801-star/FNF-FunkEngine/releases?per_page=50";

	public static function fetchStable():Array<InstallRelease>
	{
		var response:String = null;
		var failure:String = null;
		var statusCode = 0;
		var request = new Http(API_URL);
		request.setHeader("User-Agent", "FunkEngineInstaller");
		request.setHeader("Accept", "application/vnd.github+json");
		request.onStatus = (status) -> statusCode = status;
		request.onData = (data) -> response = data;
		request.onError = (error) -> failure = error;
		request.request(false);

		if (failure != null)
			throw new haxe.Exception('Could not query the public Funk Engine releases: $failure');
		if (statusCode != 200)
			throw new haxe.Exception('GitHub returned HTTP $statusCode while querying Funk Engine releases.');
		if (response == null)
			throw new haxe.Exception("GitHub returned an empty releases response.");
		return ReleaseCatalog.parse(response);
	}
}
