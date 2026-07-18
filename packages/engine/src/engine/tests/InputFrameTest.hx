package engine.tests;

import utest.Test;
import utest.Assert;
import engine.InputFrame;
import engine.ReplayTape;

class InputFrameTest extends Test {
	function testInputFrameCreation() {
		var f:InputFrame = {pressed: true, tick: 0};
		Assert.isTrue(f.pressed);
		Assert.equals(0, f.tick);
	}

	function testReplayTapeRoundTrip() {
		var frames:Array<InputFrame> = [{pressed: true, tick: 0}, {pressed: false, tick: 1}, {pressed: true, tick: 2},];
		var tape:ReplayTape = {seed: 42, frames: frames};
		var serialized = haxe.Serializer.run(tape);
		var deserialized:ReplayTape = haxe.Unserializer.run(serialized);
		Assert.equals(tape.seed, deserialized.seed);
		Assert.equals(tape.frames.length, deserialized.frames.length);
		for (i in 0...tape.frames.length) {
			Assert.equals(tape.frames[i].pressed, deserialized.frames[i].pressed);
			Assert.equals(tape.frames[i].tick, deserialized.frames[i].tick);
		}
	}
}
