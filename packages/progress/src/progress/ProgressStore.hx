package progress;

typedef GameProgress = {
	var gameId:String;
	var pbScore:Int;
	var pbGhostTape:String;
	var bestMedal:Medal;
	var sessions:Array<SessionResult>;
}

typedef ProgressData = {
	var version:Int;
	var games:Map<String, GameProgress>;
}

class ProgressStore {
	var data:ProgressData;

	public function new() {
		data = {version: 1, games: new Map()};
	}

	public function getGameProgress(gameId:String):GameProgress {
		if (!data.games.exists(gameId)) {
			data.games.set(gameId, {
				gameId: gameId,
				pbScore: 0,
				pbGhostTape: "",
				bestMedal: None,
				sessions: []
			});
		}
		return data.games.get(gameId);
	}

	public function recordSession(result:SessionResult):Bool {
		var gp = getGameProgress(result.gameId);
		gp.sessions.push(result);

		var medalResult = MedalLadder.evaluate(result.score, gp.bestMedal);
		if (medalResult != gp.bestMedal) {
			gp.bestMedal = medalResult;
		}

		if (result.score > gp.pbScore) {
			gp.pbScore = result.score;
			gp.pbGhostTape = result.replayTape;
			return true;
		}

		return false;
	}

	public function serialize():String {
		return haxe.Serializer.run(data);
	}

	public function deserialize(input:String):Void {
		try {
			var parsed:ProgressData = haxe.Unserializer.run(input);
			if (parsed.version < 1 || parsed.version > 1) {
				data = {version: 1, games: new Map()};
				return;
			}
			data = parsed;
		} catch (e:Dynamic) {
			data = {version: 1, games: new Map()};
		}
	}
}
