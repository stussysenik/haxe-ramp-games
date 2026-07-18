package progress.tests;

import utest.Test;
import utest.Assert;
import progress.ProgressStore;
import progress.SessionResult;
import progress.MedalLadder;
import progress.Medal;

class ProgressTest extends Test {
	function testNewPBStoresGhost() {
		var store = new ProgressStore();
		var r1:SessionResult = {
			gameId: "ramp",
			score: 5000,
			medal: Bronze,
			replayTape: "tape1"
		};
		var r2:SessionResult = {
			gameId: "ramp",
			score: 8000,
			medal: Silver,
			replayTape: "tape2"
		};
		var r3:SessionResult = {
			gameId: "ramp",
			score: 3000,
			medal: None,
			replayTape: "tape3"
		};

		var isPB1 = store.recordSession(r1);
		Assert.isTrue(isPB1);

		var isPB2 = store.recordSession(r2);
		Assert.isTrue(isPB2);

		var isPB3 = store.recordSession(r3);
		Assert.isFalse(isPB3);

		var gp = store.getGameProgress("ramp");
		Assert.equals(8000, gp.pbScore);
		Assert.equals("tape2", gp.pbGhostTape);
		Assert.equals(3, gp.sessions.length);
	}

	function testMedalLadderBronze() {
		var result = MedalLadder.evaluate(1000, None);
		Assert.equals(Bronze, result);
	}

	function testMedalLadderSilver() {
		var result = MedalLadder.evaluate(2500, Bronze);
		Assert.equals(Silver, result);
	}

	function testMedalLadderGold() {
		var result = MedalLadder.evaluate(5000, Silver);
		Assert.equals(Gold, result);
	}

	function testMedalLadderFission() {
		var result = MedalLadder.evaluate(10000, Gold);
		Assert.equals(Fission, result);
	}

	function testMedalLadderBelowThreshold() {
		var result = MedalLadder.evaluate(500, None);
		Assert.equals(None, result);
	}

	function testSaveRoundTripLossless() {
		var store = new ProgressStore();
		store.recordSession({
			gameId: "ramp",
			score: 5000,
			medal: Bronze,
			replayTape: "tape1"
		});

		var serialized = store.serialize();
		var loaded = new ProgressStore();
		loaded.deserialize(serialized);

		var gp = loaded.getGameProgress("ramp");
		Assert.equals(5000, gp.pbScore);
		Assert.equals("tape1", gp.pbGhostTape);
	}

	function testCorruptSaveFailsSafe() {
		var store = new ProgressStore();
		store.deserialize("corrupt data that will not parse");
		var gp = store.getGameProgress("ramp");
		Assert.equals(0, gp.pbScore);
	}

	function testUnknownVersionFailsSafe() {
		var store = new ProgressStore();
		store.deserialize(haxe.Serializer.run({version: 999, games: new Map<String, Dynamic>()}));
		var gp = store.getGameProgress("ramp");
		Assert.equals(0, gp.pbScore);
	}
}
