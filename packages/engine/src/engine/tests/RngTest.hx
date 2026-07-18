package engine.tests;

import utest.Test;
import utest.Assert;
import engine.Rng;

class RngTest extends Test {
	function testSameSeedSameSequence() {
		var a = new Rng(42);
		var b = new Rng(42);
		for (i in 0...100) {
			Assert.equals(a.next(), b.next());
		}
	}

	function testDifferentSeedDifferentSequence() {
		var a = new Rng(42);
		var b = new Rng(99);
		var match = true;
		for (i in 0...100) {
			if (a.next() != b.next()) {
				match = false;
				break;
			}
		}
		Assert.isFalse(match);
	}

	function testNextFloatRange() {
		var r = new Rng(7);
		for (i in 0...1000) {
			var f = r.nextFloat();
			Assert.isTrue(f >= 0.0);
			Assert.isTrue(f < 1.0);
		}
	}

	function testDistributionSmoke() {
		var r = new Rng(13);
		var counts = [0, 0, 0, 0];
		for (i in 0...1000) {
			var n = r.nextInt(4);
			counts[n]++;
		}
		for (c in counts) {
			Assert.isTrue(c > 150, "expected > 150 in bin, got " + c);
		}
	}
}
