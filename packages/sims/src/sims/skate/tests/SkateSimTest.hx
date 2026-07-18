package sims.skate.tests;

import utest.Test;
import utest.Assert;
import sims.skate.SkateSim;
import sims.skate.SkateState;
import engine.InputFrame;
import engine.Rng;

class SkateSimTest extends Test {
	var sim:SkateSim;

	function setup() {
		sim = new SkateSim();
	}

	function testInitialStateIsGrounded() {
		var s = SkateSim.initialState();
		Assert.equals(Grounded, s.phase);
	}

	function testLaunchTransitionsToAirborne() {
		var s = SkateSim.initialState();
		var r = sim.step(s, {pressed: true, tick: 0});
		Assert.equals(Airborne, r.state.phase);
	}

	function testLandingInsideWindow() {
		var state = SkateSim.initialState();
		state.speed = 200;
		state = sim.step(state, {pressed: true, tick: 0}).state;

		for (i in 0...25) {
			state = sim.step(state, {pressed: false, tick: i + 1}).state;
		}

		Assert.equals(Grounded, state.phase);
		Assert.isTrue(state.score > 0);
	}

	function testLandingOutsideWindowBails() {
		var state = SkateSim.initialState();
		state.speed = 200;
		state = sim.step(state, {pressed: true, tick: 0}).state;

		for (i in 0...5) {
			state = sim.step(state, {pressed: true, tick: i + 1}).state;
		}

		for (i in 5...30) {
			state = sim.step(state, {pressed: false, tick: i + 1}).state;
		}

		Assert.equals(Bailed, state.phase);
		Assert.equals(0, state.combo);
	}

	function testChainedTricksMultiplyScore() {
		var state = SkateSim.initialState();
		state.speed = 300;

		state = sim.step(state, {pressed: true, tick: 0}).state;
		for (i in 0...25)
			state = sim.step(state, {pressed: false, tick: i + 1}).state;
		var score1 = state.score;
		Assert.equals(Grounded, state.phase);

		state.speed = 300;
		state = sim.step(state, {pressed: true, tick: 200}).state;
		for (i in 0...25)
			state = sim.step(state, {pressed: false, tick: 201 + i}).state;
		var score2 = state.score;

		Assert.isTrue(score2 > score1 * 1.5);
	}

	function testBailForfeitsCombo() {
		var state = SkateSim.initialState();
		state.speed = 300;

		state = sim.step(state, {pressed: true, tick: 0}).state;
		for (i in 0...25)
			state = sim.step(state, {pressed: false, tick: i + 1}).state;
		var preBailScore = state.score;
		Assert.equals(Grounded, state.phase);

		state.speed = 300;
		state = sim.step(state, {pressed: true, tick: 200}).state;
		for (i in 0...8)
			state = sim.step(state, {pressed: true, tick: 201 + i}).state;
		for (i in 8...35)
			state = sim.step(state, {pressed: false, tick: 201 + i}).state;

		Assert.equals(Bailed, state.phase);
		Assert.isTrue(state.score >= preBailScore);
	}

	function testDeterministicReplay() {
		var seed = 42;
		var rng = new Rng(seed);
		var frames:Array<InputFrame> = [];
		for (i in 0...200) {
			frames.push({pressed: rng.nextBool(), tick: i});
		}

		var simA = new SkateSim();
		var simB = new SkateSim();

		var stateA = SkateSim.initialState();
		var stateB = SkateSim.initialState();

		for (f in frames) {
			stateA = simA.step(stateA, f).state;
			stateB = simB.step(stateB, f).state;
		}

		Assert.equals(stateA.phase, stateB.phase);
		Assert.equals(stateA.score, stateB.score);
		Assert.equals(stateA.x, stateB.x);
		Assert.equals(stateA.y, stateB.y);
		Assert.equals(stateA.combo, stateB.combo);
	}
}
