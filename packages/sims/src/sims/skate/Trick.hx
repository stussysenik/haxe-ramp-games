package sims.skate;

enum TrickType {
	Kickflip;
	Heelflip;
	PopShoveIt;
	Varial;
	Grab;
	Frontside180;
	Backside180;
	McTwist;
}

typedef TrickDef = {
	var type:TrickType;
	var baseScore:Int;
	var requiredRotation:Float;
}

class TrickTable {
	public static var tricks:Array<TrickDef> = [
		{type: Kickflip, baseScore: 100, requiredRotation: 1.0},
		{type: Heelflip, baseScore: 120, requiredRotation: 1.0},
		{type: PopShoveIt, baseScore: 150, requiredRotation: 1.5},
		{type: Varial, baseScore: 200, requiredRotation: 1.5},
		{type: Grab, baseScore: 80, requiredRotation: 0.0},
		{type: Frontside180, baseScore: 180, requiredRotation: 3.14},
		{type: Backside180, baseScore: 180, requiredRotation: 3.14},
		{type: McTwist, baseScore: 500, requiredRotation: 4.71},
	];
}
