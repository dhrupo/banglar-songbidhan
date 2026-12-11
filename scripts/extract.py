"""Turn downloaded bdlaws act-367 section pages into data/constitution.json."""
import html
import json
import re
import sys
from pathlib import Path


def decode(raw: bytes) -> str:
    if raw[:2] in (b"\xfe\xff", b"\xff\xfe"):
        return raw.decode("utf-16")
    return raw.decode("utf-8", "replace")


def clean(fragment: str) -> str:
    fragment = re.sub(r'<div class="clbr">.*?</div>|<br\s*/?>|</p>', "\n", fragment)
    fragment = re.sub(r"<sup[^>]*>(.*?)</sup>", r"[^\1]", fragment, flags=re.S)
    text = html.unescape(re.sub(r"<[^>]+>", "", fragment)).replace("‌", "").replace("‍", "")
    lines = (re.sub(r"[ \t\xa0]+", " ", line).strip() for line in text.splitlines())
    return "\n".join(line for line in lines if line)


def block(page: str, css_class: str) -> str:
    match = re.search(r'<div class="[^"]*\b%s\b[^"]*"[^>]*>(.*?)</div>\s*(?:<div class="col-sm-9|</div>)' % css_class, page, re.S)
    return match.group(1) if match else ""


# Omitted entries carry no number in their text; bdlaws' index page names them.
OMITTED_LABELS = {
    "24608": "58A", "41507": "58B-58E", "34344": "117A",
    "30033": "58A", "30039": "58B-58E", "35083": "117A",
}
BANGLA_TO_LATIN = str.maketrans("০১২৩৪৫৬৭৮৯কখগঘঙ", "0123456789ABCDE")
ARTICLE_NUMBER = re.compile(r"(?:\[\^[^\]]*\])*\[?\s*([0-9০-৯]+[A-Zক-ঙ]*)\s*[.৷।]")


def parse_section(page_id: str, page: str) -> dict:
    title = clean(block(page, "txt-head"))
    details = page[page.find('id="sec-dec"'):page.find("footnoteListAll")]
    details = details[details.find(">") + 1:]
    body = clean(details[:details.rfind("<hr")])
    notes = []
    for mark, note in re.findall(r"<li class='footnoteList'><h6[^>]*>\s*<sup[^>]*>(.*?)</sup>\s*</h6>(.*?)</li>", page, re.S):
        notes.append({"mark": clean(mark), "text": clean(note)})
    number = ARTICLE_NUMBER.match(body)
    return {
        "page": page_id,
        "number": number.group(1).translate(BANGLA_TO_LATIN) if number else OMITTED_LABELS.get(page_id, ""),
        "title": title,
        "text": body,
        "footnotes": notes,
    }


def main(ids_file: str, pages_dir: str, out_file: str) -> None:
    ids = Path(ids_file).read_text().split()
    sections = [parse_section(i, decode((Path(pages_dir) / f"{i}.html").read_bytes())) for i in ids]
    Path(out_file).write_text(json.dumps(sections, ensure_ascii=False, indent=1) + "\n")
    print(f"{len(sections)} sections, {sum(len(s['footnotes']) for s in sections)} footnotes")


if __name__ == "__main__":
    main(*sys.argv[1:4])
