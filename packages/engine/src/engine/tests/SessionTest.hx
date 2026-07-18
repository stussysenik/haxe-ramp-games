package engine.tests;

import utest.Test;
import utest.Assert;
import engine.InputFrame;
import engine.Session;
import engine.SimEvent;
import engine.StepResult;

class SessionTest extends Test {
	function testStepPurity() {
		var sim:Sim = {step: testStepFn};
		var state = {value: 0};
		var input:InputFrame = {pressed: true, tick: 0};

		var r1 = Session.step(state, input, sim);
		var r2 = Session.step(state, input, sim);

		Assert.equals(r1.state.value, r2.state.value);
		Assert.equals(r1.events.length, r2.events.length);
		Assert.equals(0, state.value);
	}

	function testStepWithNoInput() {
		var sim:Sim = {
			step: function(s, i) {
				return {state: s, events: []};
			}
		};
		var state = {value: 5};
		var r = Session.step(state, null, sim);
		Assert.equals(5, r.state.value);
	}

	static function testStepFn(s:Dynamic, input:Null<InputFrame>):StepResult {
		var events:Array<SimEvent> = [];
		var state:{value:Int} = cast s;
		var newState = {value: state.value};
		if (input != null && input.pressed) {
			newState.value++;
			events.push({name: "increment", data: {amount: 1}});
		}
		return {state: newState, events: events};
	}
}
