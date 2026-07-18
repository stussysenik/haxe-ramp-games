package engine.tests;

import utest.Test;
import utest.Assert;
import engine.Rng;
import engine.InputFrame;
import engine.Session;
import engine.SimEvent;
import engine.StepResult;
import engine.ReplayTape;

class DeterminismTest extends Test {
	function testDeterminismProperty() {
		var seed = 42;
		var rng = new Rng(seed);
		var frames:Array<InputFrame> = [];
		for (i in 0...100) {
			frames.push({pressed: rng.nextInt(2) == 0, tick: i});
		}

		var sim:Sim = {step: detStepFn};
		var state1:DetState = {value: 0, rng: new engine.Rng(seed), counter: 0};
		var state2:DetState = {value: 0, rng: new engine.Rng(seed), counter: 0};

		for (f in frames) {
			var r1 = Session.step(state1, f, sim);
			var r2 = Session.step(state2, f, sim);
			state1 = r1.state;
			state2 = r2.state;
		}

		Assert.equals(state1.value, state2.value);
		Assert.equals(state1.counter, state2.counter);
	}

	static function detStepFn(s:Dynamic, input:Null<InputFrame>):StepResult {
		var events:Array<SimEvent> = [];
		var state:DetState = cast s;
		var rng = state.rng.clone();
		var v = rng.next();
		var newState:DetState = {
			value: state.value + v,
			rng: rng,
			counter: state.counter + (input != null && input.pressed ? 1 : 0),
		};
		return {state: newState, events: events};
	}
}

typedef DetState = {
	var value:Int;
	var rng:Rng;
	var counter:Int;
}
