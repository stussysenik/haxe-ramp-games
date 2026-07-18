package sims.skate;

enum SkatePhase {
	Grounded;
	Airborne;
	Grinding;
	Bailed;
}

typedef SkateState = {
	var phase:SkatePhase;
	var x:Float;
	var y:Float;
	var vx:Float;
	var vy:Float;
	var rotation:Float;
	var angularVel:Float;
	var speed:Float;
	var combo:Int;
	var comboScore:Int;
	var score:Int;
	var onTransition:Bool;
	var transitionTimer:Float;
}
