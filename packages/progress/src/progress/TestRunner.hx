package progress;

import utest.Runner;
import utest.ui.Report;

class TestRunner {
	public static function main() {
		var runner = new Runner();
		runner.addCase(new progress.tests.ProgressTest());
		Report.create(runner);
		runner.run();
	}
}
