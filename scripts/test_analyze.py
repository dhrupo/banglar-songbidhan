import json
import math
import unittest
from pathlib import Path

import analyze


def article(number, *amendments):
    return {"number": number, "history": [{"amendment": a} for a in amendments]}


class AmendmentRhythmTest(unittest.TestCase):
    def test_decade_counts_include_empty_decades(self):
        self.assertEqual(analyze.decade_counts([1973, 1975, 1991, 1991], until=2026),
                         {1970: 2, 1980: 0, 1990: 2, 2000: 0, 2010: 0, 2020: 0})

    def test_gaps_between_amendments(self):
        self.assertEqual(analyze.amendment_gaps([1973, 1973, 1979, 1991]), [0, 6, 12])


class PoissonTest(unittest.TestCase):
    def test_exact_interval_matches_published_table(self):
        # Garwood exact 95% limits for k = 0, 4, 17 (chi-square tables).
        for k, low, high in ((0, 0.0, 3.689), (4, 1.090, 10.242), (17, 9.903, 27.219)):
            got = analyze.poisson_interval(k)
            self.assertAlmostEqual(got[0], low, places=3)
            self.assertAlmostEqual(got[1], high, places=3)

    def test_projection_scales_rate_to_the_horizon(self):
        p = analyze.projection([1980, 1990, 2000, 2010], since=1970, until=2010, horizon=10)
        self.assertEqual(p["count"], 4)
        self.assertEqual(p["years"], 40)
        self.assertAlmostEqual(p["expected"], 1.0)
        self.assertAlmostEqual(p["low"], 1.090 / 4, places=3)
        self.assertAlmostEqual(p["high"], 10.242 / 4, places=3)
        self.assertAlmostEqual(p["chance_at_least_one"], 1 - math.exp(-1.0))

    def test_projection_counts_only_years_inside_the_window(self):
        self.assertEqual(analyze.projection([1973, 1996, 2004], since=1996, until=2026, horizon=10)["count"], 1)


class ConcentrationTest(unittest.TestCase):
    def test_gini_of_one_article_holding_everything(self):
        self.assertAlmostEqual(analyze.gini([0, 0, 0, 4]), 0.75)

    def test_gini_of_equal_changes_is_zero(self):
        self.assertAlmostEqual(analyze.gini([2, 2, 2]), 0.0)

    def test_lorenz_curve_points(self):
        self.assertEqual(analyze.lorenz([0, 0, 0, 4]), [[0, 0], [0.25, 0], [0.5, 0], [0.75, 0], [1, 1]])

    def test_top_share(self):
        self.assertAlmostEqual(analyze.top_share([5, 1, 1, 1, 1, 1, 0, 0, 0, 0], fraction=0.1), 0.5)


class ArticleChangeTest(unittest.TestCase):
    ARTICLES = [article("1", "Fifteenth"), article("2", "Eighth", "Fifteenth", "Fifteenth"),
                article("3", "Fourth", "Twelfth", "Fifteenth"), article("4"), article("5", None)]

    def test_recurrence_ranks_by_distinct_amendments(self):
        r = analyze.recurrence(self.ARTICLES)
        self.assertEqual([(a["number"], a["amendments"]) for a in r["articles"]], [("3", 3), ("2", 2)])
        self.assertEqual(r["changed"], 3)
        self.assertAlmostEqual(r["changed_again_share"], 2 / 3)

    def test_changes_per_article_counts_distinct_amendments(self):
        self.assertEqual(analyze.changes_per_article(self.ARTICLES), [1, 2, 3, 0, 0])

    def test_cochange_edges_count_shared_amendments(self):
        edges = analyze.cochange_edges([{"touches": ["1", "2", "3"]}, {"touches": ["2", "3"]}, {"touches": []}])
        self.assertEqual(edges, [{"a": "2", "b": "3", "weight": 2}, {"a": "1", "b": "2", "weight": 1},
                                 {"a": "1", "b": "3", "weight": 1}])


class CourtTest(unittest.TestCase):
    def test_years_until_ruling_use_the_first_year_after_the_amendment(self):
        rulings = analyze.court_rulings([
            {"ordinal": 5, "year": 1979, "court": {"status": "struck-down", "note": "Appellate Division, 2010"}},
            {"ordinal": 16, "year": 2014, "court": {"status": "struck-down", "note": "High Court Division 2016, Appellate Division 2017"}},
            {"ordinal": 1, "year": 1973, "court": {"status": "in-force"}},
        ])
        self.assertEqual(rulings, [{"ordinal": 5, "status": "struck-down", "ruling_year": 2010, "years_until_ruling": 31},
                                   {"ordinal": 16, "status": "struck-down", "ruling_year": 2016, "years_until_ruling": 2}])


class BanglaTest(unittest.TestCase):
    def test_bangla_text_links_to_the_act_957_section(self):
        out = analyze.build_bangla_text([{"page": "30014", "number": "47A", "title": "অপরাধ", "text": "৪৭ক।", "footnotes": []}])
        self.assertEqual(out["47A"]["url"], "https://bdlaws.minlaw.gov.bd/act-957/section-30014.html")

    def test_bangla_text_uses_one_spelling_for_ya_with_nukta(self):
        precomposed = "মেয়াদ"
        out = analyze.build_bangla_text([{"page": "1", "number": "96", "title": precomposed, "text": precomposed,
                                          "footnotes": [{"mark": "1", "text": precomposed}]}])
        decomposed = "মেয়াদ"
        self.assertEqual(out["96"]["title"], decomposed)
        self.assertEqual(out["96"]["text"], decomposed)
        self.assertEqual(out["96"]["footnotes"][0]["text"], decomposed)

    def test_every_amendment_and_finding_in_the_export_has_bangla(self):
        data = json.loads((Path(__file__).parent.parent / "docs/data.json").read_text())
        self.assertEqual(sorted(analyze.AMENDMENTS_BN), [a["ordinal"] for a in data["amendments"]])
        missing = [f["message"] for f in data["findings"] if f["message"] not in analyze.FINDINGS_BN]
        self.assertEqual(missing, [])
        noted = sorted(a["ordinal"] for a in data["amendments"] if "note" in a["court"])
        self.assertEqual(sorted(analyze.COURT_NOTES_BN), noted)


def era_on(day):
    return next(era for era in analyze.ERAS if era["start"] <= day and (era["end"] is None or day < era["end"]))


class GovernmentTest(unittest.TestCase):
    def test_eras_start_1971_and_touch_end_to_start(self):
        self.assertEqual(analyze.ERAS[0]["start"], "1971-04-17")
        for earlier, later in zip(analyze.ERAS, analyze.ERAS[1:]):
            self.assertEqual(earlier["end"], later["start"])

    def test_last_era_is_open_to_today(self):
        self.assertEqual([era["end"] for era in analyze.ERAS].count(None), 1)
        self.assertIsNone(analyze.ERAS[-1]["end"])
        self.assertEqual(analyze.ERAS[-1]["start"], "2026-02-17")

    def test_every_amendment_has_parliament_and_party(self):
        out = analyze.build_analysis(DATA, as_of=2026)["amendments_bn"]
        self.assertEqual(sorted(out), list(range(1, 18)))
        for ordinal, row in out.items():
            self.assertTrue(row["parliament"] and row["party"] and row["passed"], ordinal)
        self.assertEqual((out[8]["parliament"], out[8]["party"]), (4, "জাতীয় পার্টি"))

    def test_amendment_party_matches_its_era(self):
        mismatched = sorted(ordinal for ordinal, row in analyze.PASSED_BY.items()
                            if era_on(row["passed"])["name"] != row["party"])
        self.assertEqual(mismatched, [5, 7])
        self.assertEqual(era_on("1979-04-06")["name"], "সামরিক শাসন")
        self.assertEqual(era_on("1986-11-10")["name"], "সামরিক শাসন")

    def test_2024_interim_era_records_its_swearing_in_date(self):
        interim = next(era for era in analyze.ERAS if era["start"] == "2024-08-05")
        self.assertEqual(interim["sworn_in"], "2024-08-08")
        self.assertEqual([era["start"] for era in analyze.ERAS if era["sworn_in"]], ["2024-08-05"])

    def test_analysis_lists_eras_and_sources(self):
        out = analyze.build_analysis(DATA, as_of=2026)
        self.assertEqual(out["eras"], analyze.ERAS)
        self.assertTrue(all(source.startswith("https://") for source in out["sources"]))


DATA = json.loads((Path(__file__).parent.parent / "docs/data.json").read_text())


if __name__ == "__main__":
    unittest.main()
