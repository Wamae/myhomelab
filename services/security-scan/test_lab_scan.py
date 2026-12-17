"""python3 -m unittest, run by `just check`."""
import importlib.machinery, importlib.util, os, pathlib, tempfile, unittest

here = pathlib.Path(__file__).parent
os.environ["LAB_SCAN_CONF"] = str(here / "config.json.example")
loader = importlib.machinery.SourceFileLoader("lab_scan", str(here / "lab-scan"))
scan = importlib.util.module_from_spec(importlib.util.spec_from_loader("lab_scan", loader))
loader.exec_module(scan)


class Ranges(unittest.TestCase):
    def test_advisory_ranges(self):
        for have, ranges, want in [
            ("2.49.9", "< 2.50.9", True), ("2.49.9", ">= 2.50.0, < 2.50.9", False),
            ("2.4.0", ">= 2.0.0, <= 2.5.0", True), ("2.8.0", ">= 2.0.0, <= 2.5.0", False),
            ("9.3.1", ">=9.2.0 <9.2.10 >=9.3.0 <9.3.4", True), ("13.3.2", ">=9.2.0 <9.2.10 >=9.3.0 <9.3.4", False),
            ("13.3.2", ">=8.1", False), ("6.3", "<= 6.5", True), ("6.6", "<= 6.5", False), ("6.6", None, False),
        ]:
            self.assertEqual(scan.affected(have, ranges), want, (have, ranges))


class VersionLines(unittest.TestCase):
    def test_only_the_installed_line_counts(self):
        def entries(*fixes):
            return [{"vulnerable_version_range": f"< {f}", "patched_versions": f">= {f}"} for f in fixes]
        for have, fixes, want in [
            ("2.49.9", ("2.50.9", "3.5.6", "3.6.1"), True), ("2.50.9", ("2.50.9", "3.5.6", "3.6.1"), False),
            ("2.49.9", ("2.49.2", "3.4.0"), False), ("2.47.7", ("2.47.6", "2.48.3", "3.2.2"), False),
            ("2.48.1", ("2.47.6", "2.48.3"), True), ("2.49.9", ("3.0.1",), True),
        ]:
            self.assertEqual(scan.exposed(have, entries(*fixes)), want, (have, fixes))


class Versions(unittest.TestCase):
    def test_release_names(self):
        for tag, want in [("n8n@3.6.6", "3.6.6"), ("v3.17.0", "3.17.0"), ("6.6.1", "6.6.1")]:
            self.assertEqual(scan.number(tag), want)


class Message(unittest.TestCase):
    def test_no_alarm_when_debian_is_not_affected(self):
        rep = scan.Report()
        rep.add("n8n", "CVE-5", "Negligible", "openssh", False, kev=True)
        self.assertNotIn("Attackers", scan.message(rep, [], None)[0])

    def report(self):
        rep = scan.Report()
        rep.add("node-01", "CVE-1", "Critical", "openssl", True, kev=True)
        rep.add("n8n", "CVE-1", "Critical", "openssl", True, kev=True)
        rep.add("n8n", "CVE-2", "High", "<tar>", True)
        rep.add("n8n", "CVE-3", "Critical", "unfixable", False)
        return rep

    def test_counts_each_issue_once_and_only_if_fixable(self):
        text, total = scan.message(self.report(), [], None)
        self.assertEqual(total, {"CVE-1", "CVE-2"})
        self.assertIn("<b>2</b> serious issues can be fixed by updating (1 critical)", text)
        self.assertIn("Attackers are using these", text)
        self.assertNotIn("New since", text)

    def test_new_and_fixed_since_last_time(self):
        text, _ = scan.message(self.report(), [], {"CVE-1", "CVE-9"})
        self.assertIn("New since the last check: 1", text)
        self.assertIn("&lt;tar&gt;", text)
        self.assertIn("✅ 1 fixed", text)


if __name__ == "__main__":
    unittest.main()
