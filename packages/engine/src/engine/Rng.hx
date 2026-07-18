package engine;

class Rng {
	var state:Int;

	public function new(seed:Int) {
		this.state = seed;
	}

	public function next():Int {
		state = (state * 1103515245 + 12345) & 0x7fffffff;
		return state;
	}

	public function nextFloat():Float {
		return next() / 2147483648.0;
	}

	public function nextInt(n:Int):Int {
		return next() % n;
	}

	public function nextBool():Bool {
		return next() > 1073741824;
	}

	public function clone():Rng {
		var r = new Rng(0);
		r.state = state;
		return r;
	}
}
