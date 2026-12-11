import unittest

import extract


def section_page(title: str, body: str) -> str:
    return (
        f'<div class="col-sm-3 txt-head">{title}</div><div class="col-sm-9 txt-details" id="sec-dec">{body}</div>'
        '<hr/><div class="footnoteListAll"><ul></ul></div>'
    )


class ArticleNumberTest(unittest.TestCase):
    def test_english_number_is_read(self):
        self.assertEqual(extract.parse_section("1", section_page("Monuments", "24. The State shall..."))["number"], "24")

    def test_bangla_digits_with_dari_are_read(self):
        self.assertEqual(extract.parse_section("1", section_page("স্মৃতিনিদর্শন", "২৪৷ বিশেষ ..."))["number"], "24")

    def test_bangla_letter_suffix_becomes_latin(self):
        page = section_page("অপরাধ", "[^1][৪৭ক। (১) যে ব্যক্তির ...")
        self.assertEqual(extract.parse_section("1", page)["number"], "47A")
        self.assertEqual(extract.parse_section("1", section_page("ক", "১৪১গ। (১) ..."))["number"], "141C")

    def test_bangla_omitted_pages_use_the_fixed_labels(self):
        for page_id, label in (("30033", "58A"), ("30039", "58B-58E"), ("35083", "117A")):
            self.assertEqual(extract.parse_section(page_id, section_page("[বিলুপ্ত]", "[^1][***]"))["number"], label)


if __name__ == "__main__":
    unittest.main()
