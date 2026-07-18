package progress;

class MedalLadder {
	public static var thresholds:Array<{medal:Medal, minScore:Int}> = [
		{medal: Bronze, minScore: 1000},
		{medal: Silver, minScore: 2500},
		{medal: Gold, minScore: 5000},
		{medal: Fission, minScore: 10000},
	];

	public static function evaluate(score:Int, current:Medal):Medal {
		var best = current;
		for (t in thresholds) {
			if (score >= t.minScore) {
				if (getRank(t.medal) > getRank(best)) {
					best = t.medal;
				}
			}
		}
		return best;
	}

	static function getRank(m:Medal):Int {
		return switch (m) {
			case None: 0;
			case Bronze: 1;
			case Silver: 2;
			case Gold: 3;
			case Fission: 4;
		}
	}
}
