package sims.skate;

import engine.InputFrame;
import engine.SimEvent;
import engine.StepResult;

class SkateSim {
	var config:SkateConfig;

	public function new(?config:SkateConfig) {
		this.config = config != null ? config : DefaultConfig.data;
	}

	public function step(state:SkateState, input:Null<InputFrame>):StepResult {
		var events:Array<SimEvent> = [];
		var s = cloneState(state);
		s.comboScore = 0;

		if (s.phase == Bailed) {
			return {state: s, events: events};
		}

		if (input != null && input.pressed) {
			var r = handleInput(s);
			s = r.state;
			events = events.concat(r.events);
		}

		s = applyPhysics(s, input);

		s = resolveTransitions(s, events);

		return {state: s, events: events};
	}

	function applyPhysics(state:SkateState, input:Null<InputFrame>):SkateState {
		var s = cloneState(state);

		if (s.phase == Grounded) {
			s.vy += config.gravity * (1.0 / 60.0);
			s.x += s.vx * (1.0 / 60.0);
			s.y += s.vy * (1.0 / 60.0);
			s.speed *= config.friction;

			if (s.y <= 0) {
				s.y = 0;
				s.vy = 0;
			}
		} else if (s.phase == Airborne) {
			s.vy += config.gravity * (1.0 / 60.0);
			s.x += s.vx * (1.0 / 60.0);
			s.y += s.vy * (1.0 / 60.0);
			s.rotation += s.angularVel * (1.0 / 60.0);
		} else if (s.phase == Grinding) {
			s.speed *= config.grindFriction;
			if (s.speed < config.minLandingSpeed) {
				s.phase = Grounded;
			}
		}

		return s;
	}

	function handleInput(state:SkateState):{state:SkateState, events:Array<SimEvent>} {
		var s = cloneState(state);
		var events:Array<SimEvent> = [];

		if (s.phase == Grounded && s.speed > config.minLandingSpeed) {
			s.phase = Airborne;
			s.vy = 300.0;
			s.y = 1.0;
			s.angularVel = 0.0;
			events.push({name: "launch", data: {}});
		} else if (s.phase == Airborne) {
			s.angularVel += 4.0;
		}

		return {state: s, events: events};
	}

	function resolveTransitions(state:SkateState, events:Array<SimEvent>):SkateState {
		var s = cloneState(state);

		if (s.phase == Airborne && s.y <= 0) {
			if (Math.abs(s.rotation % 6.28) < config.landingWindow) {
				s.phase = Grounded;
				s.vy = 0;
				s.y = 0;
				s.angularVel = 0;
				s.combo++;
				s.comboScore = 100 * s.combo;
				s.score += s.comboScore;
				events.push({
					name: "land_clean",
					data: {scoreGained: s.comboScore, comboMultiplier: s.combo, trickName: "clean_landing"}
				});
			} else {
				s.phase = Bailed;
				s.combo = 0;
				s.comboScore = 0;
				events.push({name: "bail", data: {}});
			}
		}

		return s;
	}

	function cloneState(s:SkateState):SkateState {
		return {
			phase: s.phase,
			x: s.x,
			y: s.y,
			vx: s.vx,
			vy: s.vy,
			rotation: s.rotation,
			angularVel: s.angularVel,
			speed: s.speed,
			combo: s.combo,
			comboScore: s.comboScore,
			score: s.score,
			onTransition: s.onTransition,
			transitionTimer: s.transitionTimer,
		};
	}

	public static function initialState():SkateState {
		return {
			phase: Grounded,
			x: 0,
			y: 0,
			vx: 100,
			vy: 0,
			rotation: 0,
			angularVel: 0,
			speed: 100,
			combo: 0,
			comboScore: 0,
			score: 0,
			onTransition: false,
			transitionTimer: 0,
		};
	}
}
