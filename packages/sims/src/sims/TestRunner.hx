package sims;

import utest.Runner;
import utest.ui.Report;

class TestRunner {
	public static function main() {
		var runner = new Runner();
		runner.addCase(new skate.tests.SkateSimTest());
		Report.create(runner);
		runner.run();
	}
}
