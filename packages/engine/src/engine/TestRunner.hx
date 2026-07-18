package engine;

import utest.Runner;
import utest.ui.Report;

class TestRunner {
	public static function main() {
		var runner = new Runner();
		runner.addCase(new tests.RngTest());
		runner.addCase(new tests.InputFrameTest());
		runner.addCase(new tests.SessionTest());
		runner.addCase(new tests.DeterminismTest());
		Report.create(runner);
		runner.run();
	}
}
