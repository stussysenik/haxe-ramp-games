import utest.Runner;
import utest.ui.Report;

class TestRunner {
	public static function main() {
		var runner = new Runner();
		runner.addCase(new engine.tests.RngTest());
		runner.addCase(new engine.tests.InputFrameTest());
		runner.addCase(new engine.tests.SessionTest());
		runner.addCase(new engine.tests.DeterminismTest());
		runner.addCase(new sims.skate.tests.SkateSimTest());
		runner.addCase(new progress.tests.ProgressTest());
		Report.create(runner);
		runner.run();
	}
}
