import engine.InputFrame;
import engine.ReplayTape;
import js.Browser;
import js.html.CanvasElement;
import js.html.CanvasRenderingContext2D;
import js.html.KeyboardEvent;
import progress.Medal;
import progress.MedalLadder;
import progress.ProgressStore;
import progress.SessionResult;
import sims.skate.SkateSim;
import sims.skate.SkateState;

/**
 * FISSION — RAMP: the thin canvas+keyboard shell that makes the pure skate sim
 * playable on the web. All gameplay math lives in `sims.skate.SkateSim`; this
 * file only captures input, runs the fixed-timestep loop, renders `SkateState`,
 * and persists runs through `progress.ProgressStore` (localStorage).
 */
enum Meta {
	Ready;
	Playing;
	Over;
}

class Main {
	static inline var DT:Float = 1.0 / 60.0;
	static inline var SCALE:Float = 5.0; // world units -> pixels
	static inline var GAME_ID:String = "ramp";
	static inline var SAVE_KEY:String = "fission.progress.v1";

	var canvas:CanvasElement;
	var ctx:CanvasRenderingContext2D;
	var w:Float;
	var h:Float;
	var dpr:Float;

	var sim:SkateSim;
	var state:SkateState;
	var store:ProgressStore;

	var meta:Meta = Ready;
	var tick:Int = 0;
	var acc:Float = 0.0;
	var last:Float = 0.0;

	// edge-triggered input: true only on the frame a press begins
	var pressEdge:Bool = false;
	var keyDown:Bool = false;

	// run bookkeeping
	var tapeFrames:Array<InputFrame> = [];
	var lastMedal:Medal = None;
	var lastScore:Int = 0;
	var newPb:Bool = false;

	// juice
	var shake:Float = 0.0;
	var flash:Float = 0.0;
	var flashColor:String = "#ff3b6b";
	var trail:Array<{x:Float, y:Float, r:Float}> = [];
	var particles:Array<{
		x:Float,
		y:Float,
		vx:Float,
		vy:Float,
		life:Float,
		c:String
	}> = [];
	var popups:Array<{
		x:Float,
		y:Float,
		life:Float,
		text:String
	}> = [];

	static function main() {
		new Main();
	}

	function new() {
		canvas = cast Browser.document.getElementById("game");
		ctx = canvas.getContext2d();
		store = new ProgressStore();
		loadProgress();
		sim = new SkateSim();
		state = SkateSim.initialState();
		resize();
		Browser.window.addEventListener("resize", (_) -> resize());
		Browser.document.addEventListener("keydown", onKeyDown);
		Browser.document.addEventListener("keyup", onKeyUp);
		canvas.addEventListener("pointerdown", (_) -> press());
		canvas.addEventListener("pointerup", (_) -> keyDown = false);
		Browser.window.requestAnimationFrame(frame);
	}

	// ---- input ----------------------------------------------------------

	function onKeyDown(e:KeyboardEvent) {
		if (e.repeat) {
			return;
		}
		if (e.code == "Space" || e.code == "ArrowUp" || e.code == "KeyW") {
			e.preventDefault();
			press();
		}
	}

	function onKeyUp(e:KeyboardEvent) {
		if (e.code == "Space" || e.code == "ArrowUp" || e.code == "KeyW") {
			keyDown = false;
		}
	}

	function press() {
		if (keyDown) {
			return;
		}
		keyDown = true;
		switch (meta) {
			case Ready:
				startRun();
			case Playing:
				pressEdge = true;
			case Over:
				startRun();
		}
	}

	// ---- run lifecycle --------------------------------------------------

	function startRun() {
		state = SkateSim.initialState();
		tapeFrames = [];
		tick = 0;
		acc = 0.0;
		particles = [];
		popups = [];
		trail = [];
		newPb = false;
		meta = Playing;
	}

	function endRun() {
		meta = Over;
		lastScore = state.score;
		var gp = store.getGameProgress(GAME_ID);
		lastMedal = MedalLadder.evaluate(state.score, gp.bestMedal);
		var tape:ReplayTape = {seed: 0, frames: tapeFrames};
		var result:SessionResult = {
			gameId: GAME_ID,
			score: state.score,
			medal: MedalLadder.evaluate(state.score, None),
			replayTape: haxe.Serializer.run(tape),
		};
		newPb = store.recordSession(result);
		saveProgress();
	}

	// ---- fixed-timestep loop --------------------------------------------

	function frame(now:Float) {
		if (last == 0.0) {
			last = now;
		}
		var dt = (now - last) / 1000.0;
		last = now;
		if (dt > 0.25) {
			dt = 0.25;
		}
		acc += dt;
		while (acc >= DT) {
			if (meta == Playing) {
				stepSim();
			}
			acc -= DT;
		}
		updateJuice(dt);
		render();
		Browser.window.requestAnimationFrame(frame);
	}

	function stepSim() {
		var input:Null<InputFrame> = null;
		if (pressEdge) {
			input = {pressed: true, tick: tick};
			tapeFrames.push(input);
		}
		pressEdge = false;

		var prevPhase = state.phase;
		var r = sim.step(state, input);
		state = r.state;
		tick++;

		for (ev in r.events) {
			onEvent(ev.name, ev.data);
		}

		// meta game-over: a bail, or stalling out (too slow to trick).
		var stalled = state.phase == Grounded && state.speed <= 1.0;
		if (state.phase == Bailed || (stalled && prevPhase != Bailed)) {
			endRun();
		}

		// spawn trail while in the air for a sense of arc
		if (state.phase == Airborne && tick % 2 == 0) {
			trail.push({x: state.x, y: state.y, r: 1.0});
		}
	}

	function onEvent(name:String, data:Dynamic) {
		switch (name) {
			case "launch":
				flash = 0.25;
				flashColor = "#5ad1c7";
			case "land_clean":
				var gained:Int = data.scoreGained;
				var mult:Int = data.comboMultiplier;
				shake = Math.min(shake + 4.0, 10.0);
				burst(state.x, state.y, "#ffd34e", 16);
				popups.push({
					x: state.x,
					y: state.y,
					life: 1.0,
					text: "+" + gained + (mult > 1 ? "  x" + mult : "")
				});
			case "bail":
				shake = 16.0;
				flash = 0.9;
				flashColor = "#ff3b6b";
				burst(state.x, state.y, "#ff3b6b", 24);
		}
	}

	function burst(wx:Float, wy:Float, c:String, n:Int) {
		for (i in 0...n) {
			var a = (i / n) * Math.PI * 2.0;
			var sp = 40.0 + (i % 5) * 30.0;
			particles.push({
				x: wx,
				y: wy,
				vx: Math.cos(a) * sp,
				vy: Math.sin(a) * sp + 60.0,
				life: 1.0,
				c: c
			});
		}
	}

	function updateJuice(dt:Float) {
		shake *= Math.pow(0.001, dt);
		if (shake < 0.05) {
			shake = 0.0;
		}
		flash *= Math.pow(0.02, dt);
		for (p in particles) {
			p.x += p.vx * dt;
			p.y += p.vy * dt;
			p.vy -= 120.0 * dt;
			p.life -= dt * 1.4;
		}
		particles = particles.filter((p) -> p.life > 0.0);
		for (t in trail) {
			t.r -= dt * 2.0;
		}
		trail = trail.filter((t) -> t.r > 0.0);
		for (pu in popups) {
			pu.life -= dt * 0.9;
			pu.y += dt * 6.0;
		}
		popups = popups.filter((pu) -> pu.life > 0.0);
	}

	// ---- rendering ------------------------------------------------------

	function resize() {
		dpr = Browser.window.devicePixelRatio;
		w = Browser.window.innerWidth;
		h = Browser.window.innerHeight;
		canvas.width = Std.int(w * dpr);
		canvas.height = Std.int(h * dpr);
		canvas.style.width = w + "px";
		canvas.style.height = h + "px";
	}

	inline function groundY():Float {
		return h * 0.74;
	}

	inline function skaterScreenX():Float {
		return w * 0.32;
	}

	// world x -> screen x (camera follows the skater)
	inline function sx(wx:Float):Float {
		return skaterScreenX() + (wx - state.x) * SCALE;
	}

	inline function sy(wy:Float):Float {
		return groundY() - wy * SCALE;
	}

	function render() {
		ctx.setTransform(dpr, 0, 0, dpr, 0, 0);
		var ox = shake > 0 ? (Math.sin(tick * 1.7) * shake) : 0.0;
		var oy = shake > 0 ? (Math.cos(tick * 2.3) * shake) : 0.0;
		ctx.save();
		ctx.translate(ox, oy);

		drawSky();
		drawHills();
		drawGround();
		drawTrail();
		drawSkater();
		drawParticles();
		drawPopups();

		ctx.restore();

		if (flash > 0.01) {
			ctx.save();
			ctx.globalAlpha = Math.min(flash, 0.6);
			ctx.fillStyle = flashColor;
			ctx.fillRect(0, 0, w, h);
			ctx.restore();
		}

		drawHud();
		if (meta == Ready) {
			drawReady();
		} else if (meta == Over) {
			drawOver();
		}
	}

	function drawSky() {
		var g = ctx.createLinearGradient(0, 0, 0, groundY());
		g.addColorStop(0, "#1a1030");
		g.addColorStop(0.55, "#3a1e5c");
		g.addColorStop(1, "#c65d84");
		ctx.fillStyle = g;
		ctx.fillRect(0, 0, w, h);
		// sun
		ctx.fillStyle = "#ffd88a";
		ctx.globalAlpha = 0.9;
		ctx.beginPath();
		ctx.arc(w * 0.72, groundY() - 90, 60, 0, Math.PI * 2);
		ctx.fill();
		ctx.globalAlpha = 1.0;
	}

	function drawHills() {
		// parallax silhouette, scrolls slower than the ground
		var par = state.x * SCALE * 0.25;
		ctx.fillStyle = "#2a1642";
		ctx.beginPath();
		ctx.moveTo(0, groundY());
		var step = 120.0;
		var i = -1;
		while (i * step < w + step) {
			var bx = i * step - (par % (step * 2));
			ctx.lineTo(bx, groundY() - 40 - (i % 2 == 0 ? 30 : 0));
			ctx.lineTo(bx + step, groundY());
			i++;
		}
		ctx.lineTo(w, groundY());
		ctx.closePath();
		ctx.fill();
	}

	function drawGround() {
		ctx.fillStyle = "#140d24";
		ctx.fillRect(0, groundY(), w, h - groundY());
		// deck line
		ctx.strokeStyle = "#5ad1c7";
		ctx.lineWidth = 3;
		ctx.beginPath();
		ctx.moveTo(0, groundY());
		ctx.lineTo(w, groundY());
		ctx.stroke();
		// speed ticks scrolling with camera
		ctx.strokeStyle = "rgba(90,209,199,0.35)";
		ctx.lineWidth = 2;
		var spacing = 40.0;
		var off = (state.x * SCALE) % spacing;
		var x = -off;
		while (x < w) {
			ctx.beginPath();
			ctx.moveTo(x, groundY() + 6);
			ctx.lineTo(x + 14, groundY() + 22);
			ctx.stroke();
			x += spacing;
		}
	}

	function drawTrail() {
		for (t in trail) {
			ctx.globalAlpha = t.r * 0.4;
			ctx.fillStyle = "#5ad1c7";
			ctx.beginPath();
			ctx.arc(sx(t.x), sy(t.y), 6, 0, Math.PI * 2);
			ctx.fill();
		}
		ctx.globalAlpha = 1.0;
	}

	function drawSkater() {
		var px = skaterScreenX();
		var py = sy(state.y);
		ctx.save();
		ctx.translate(px, py - 14);
		ctx.rotate(-state.rotation);
		// board
		ctx.fillStyle = "#ffd34e";
		roundRect(-22, 8, 44, 7, 4);
		ctx.fill();
		// wheels
		ctx.fillStyle = "#101018";
		ctx.beginPath();
		ctx.arc(-14, 17, 3.5, 0, Math.PI * 2);
		ctx.arc(14, 17, 3.5, 0, Math.PI * 2);
		ctx.fill();
		// rider
		ctx.fillStyle = "#ff5ec4";
		roundRect(-7, -20, 14, 26, 6);
		ctx.fill();
		ctx.fillStyle = "#ffe9f6";
		ctx.beginPath();
		ctx.arc(0, -24, 6, 0, Math.PI * 2);
		ctx.fill();
		ctx.restore();
	}

	function drawParticles() {
		for (p in particles) {
			ctx.globalAlpha = Math.max(p.life, 0.0);
			ctx.fillStyle = p.c;
			ctx.beginPath();
			ctx.arc(sx(p.x), sy(p.y), 3, 0, Math.PI * 2);
			ctx.fill();
		}
		ctx.globalAlpha = 1.0;
	}

	function drawPopups() {
		ctx.textAlign = "center";
		ctx.font = "700 22px 'Trebuchet MS', system-ui, sans-serif";
		for (pu in popups) {
			ctx.globalAlpha = Math.min(pu.life, 1.0);
			ctx.fillStyle = "#ffd34e";
			ctx.fillText(pu.text, sx(pu.x), sy(pu.y) - 40);
		}
		ctx.globalAlpha = 1.0;
	}

	// ---- HUD / overlays -------------------------------------------------

	function drawHud() {
		ctx.textAlign = "left";
		ctx.fillStyle = "#ffffff";
		ctx.font = "800 40px 'Trebuchet MS', system-ui, sans-serif";
		ctx.fillText(Std.string(state.score), 28, 56);
		ctx.font = "600 15px system-ui, sans-serif";
		ctx.fillStyle = "#9fb0c8";
		ctx.fillText("SCORE", 30, 74);

		if (state.combo > 1 && meta == Playing) {
			ctx.textAlign = "right";
			ctx.fillStyle = "#ffd34e";
			ctx.font = "800 34px 'Trebuchet MS', system-ui, sans-serif";
			ctx.fillText("x" + state.combo, w - 28, 52);
			ctx.font = "600 13px system-ui, sans-serif";
			ctx.fillStyle = "#9fb0c8";
			ctx.fillText("COMBO", w - 28, 70);
		}

		// speed / flow bar
		var frac = Math.max(0.0, Math.min(state.speed / 100.0, 1.0));
		var bw = 180.0;
		var bx = 28.0;
		var by = h - 40.0;
		ctx.fillStyle = "rgba(255,255,255,0.12)";
		roundRect(bx, by, bw, 12, 6);
		ctx.fill();
		ctx.fillStyle = frac > 0.25 ? "#5ad1c7" : "#ff8a4c";
		roundRect(bx, by, bw * frac, 12, 6);
		ctx.fill();
		ctx.fillStyle = "#9fb0c8";
		ctx.font = "600 12px system-ui, sans-serif";
		ctx.textAlign = "left";
		ctx.fillText("FLOW", bx, by - 8);

		// PB corner
		var gp = store.getGameProgress(GAME_ID);
		ctx.textAlign = "right";
		ctx.fillStyle = "#9fb0c8";
		ctx.font = "600 14px system-ui, sans-serif";
		ctx.fillText("PB " + gp.pbScore + medalTag(gp.bestMedal), w - 28, h - 30);
	}

	function drawReady() {
		dim(0.55);
		ctx.textAlign = "center";
		ctx.fillStyle = "#ffffff";
		ctx.font = "900 64px 'Trebuchet MS', system-ui, sans-serif";
		ctx.fillText("RAMP", w / 2, h / 2 - 40);
		ctx.fillStyle = "#5ad1c7";
		ctx.font = "600 20px system-ui, sans-serif";
		ctx.fillText("FISSION · Olympic 2028", w / 2, h / 2 - 6);
		ctx.fillStyle = "#e6ecf5";
		ctx.font = "500 18px system-ui, sans-serif";
		ctx.fillText("SPACE / TAP  —  ollie, then tap in the air to spin", w / 2, h / 2 + 40);
		ctx.fillText("land straight to bank the combo · a sloppy landing bails", w / 2, h / 2 + 68);
		ctx.fillStyle = "#ffd34e";
		ctx.font = "700 22px 'Trebuchet MS', system-ui, sans-serif";
		ctx.fillText("press to drop in", w / 2, h / 2 + 116);
	}

	function drawOver() {
		dim(0.62);
		ctx.textAlign = "center";
		ctx.fillStyle = "#ff5ec4";
		ctx.font = "900 52px 'Trebuchet MS', system-ui, sans-serif";
		ctx.fillText(state.phase == Bailed ? "BAIL" : "RUN OVER", w / 2, h / 2 - 70);
		ctx.fillStyle = "#ffffff";
		ctx.font = "800 60px 'Trebuchet MS', system-ui, sans-serif";
		ctx.fillText(Std.string(lastScore), w / 2, h / 2 - 4);
		ctx.fillStyle = medalColor(lastMedal);
		ctx.font = "700 26px 'Trebuchet MS', system-ui, sans-serif";
		ctx.fillText(lastMedal == None ? "no medal yet" : (medalName(lastMedal) + " medal"), w / 2, h / 2 + 36);
		if (newPb) {
			ctx.fillStyle = "#ffd34e";
			ctx.font = "700 20px system-ui, sans-serif";
			ctx.fillText("★ NEW PERSONAL BEST ★", w / 2, h / 2 + 70);
		}
		ctx.fillStyle = "#e6ecf5";
		ctx.font = "600 18px system-ui, sans-serif";
		ctx.fillText("press to run it back", w / 2, h / 2 + 116);
	}

	function dim(a:Float) {
		ctx.fillStyle = "rgba(8,5,18," + a + ")";
		ctx.fillRect(0, 0, w, h);
	}

	// ---- helpers --------------------------------------------------------

	function roundRect(x:Float, y:Float, rw:Float, rh:Float, r:Float) {
		ctx.beginPath();
		ctx.moveTo(x + r, y);
		ctx.arcTo(x + rw, y, x + rw, y + rh, r);
		ctx.arcTo(x + rw, y + rh, x, y + rh, r);
		ctx.arcTo(x, y + rh, x, y, r);
		ctx.arcTo(x, y, x + rw, y, r);
		ctx.closePath();
	}

	function medalName(m:Medal):String {
		return switch (m) {
			case None: "none";
			case Bronze: "bronze";
			case Silver: "silver";
			case Gold: "gold";
			case Fission: "FISSION";
		}
	}

	function medalColor(m:Medal):String {
		return switch (m) {
			case None: "#9fb0c8";
			case Bronze: "#cd7f32";
			case Silver: "#c0c0c0";
			case Gold: "#ffd34e";
			case Fission: "#5ad1c7";
		}
	}

	function medalTag(m:Medal):String {
		return m == None ? "" : "  · " + medalName(m);
	}

	// ---- persistence ----------------------------------------------------

	function loadProgress() {
		var raw = Browser.window.localStorage.getItem(SAVE_KEY);
		if (raw != null && raw != "") {
			store.deserialize(raw);
		}
	}

	function saveProgress() {
		Browser.window.localStorage.setItem(SAVE_KEY, store.serialize());
	}
}
