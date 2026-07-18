package engine;

class Session {
	public static function step(state:Dynamic, input:Null<InputFrame>, sim:Sim):StepResult {
		return sim.step(state, input);
	}
}
