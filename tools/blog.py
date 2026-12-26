"""Turns the Markdown drafts in ../blogs into website pages.

Handles the Markdown the drafts use: front matter, ## and ### headings, paragraphs,
- and 1. lists, | tables |, **bold**, *italic* and [links](url). A line that is only
"[Download ZeroJunk ...]" becomes the waiting-list call to action.
"""
import html
import json
import os
import re

BLOG_DIR = os.path.join(os.path.dirname(__file__), "..", "blogs")
PUBLISHED = "2026-12-23"
PUBLISHED_TEXT = "23 December 2026"


def inline(text):
    text = html.escape(text, quote=False)
    text = re.sub(r"\*\*(.+?)\*\*", r"<strong>\1</strong>", text)
    text = re.sub(r"(?<![\w*])\*(?!\s)(.+?)(?<!\s)\*(?![\w*])", r"<em>\1</em>", text)
    text = re.sub(r"\[([^\]]+)\]\(([^)\s]+)\)", lambda m: f'<a href="{html.escape(m.group(2))}">{m.group(1)}</a>', text)
    return text


def slugify(text):
    return re.sub(r"[^a-z0-9]+", "-", text.lower()).strip("-")


def parse(path):
    raw = open(path, encoding="utf-8").read()
    meta = {}
    if raw.startswith("---"):
        _, front, raw = raw.split("---", 2)
        for line in front.strip().splitlines():
            key, _, value = line.partition(":")
            meta[key.strip()] = value.strip().strip('"')
    lines = raw.strip().splitlines()
    if lines and lines[0].startswith("# "):
        meta.setdefault("title", lines[0][2:].strip())
        lines = lines[1:]
    meta["words"] = len(re.findall(r"\w+", raw))
    return meta, lines


def to_html(lines, cta_html):
    out, i = [], 0
    while i < len(lines):
        line = lines[i].rstrip()
        if not line.strip():
            i += 1
            continue
        if line.startswith("### "):
            out.append(f"<h3>{inline(line[4:])}</h3>"); i += 1; continue
        if line.startswith("## "):
            text = line[3:].strip()
            out.append(f'<h2 id="{slugify(text)}">{inline(text)}</h2>'); i += 1; continue
        if re.fullmatch(r"\[Download ZeroJunk[^\]]*\]", line.strip()):
            out.append(cta_html); i += 1; continue
        if line.startswith("|"):
            rows = []
            while i < len(lines) and lines[i].startswith("|"):
                cells = [c.strip() for c in lines[i].strip().strip("|").split("|")]
                if not all(re.fullmatch(r":?-{2,}:?", c) for c in cells):
                    rows.append(cells)
                i += 1
            head, body = rows[0], rows[1:]
            out.append('<div class="table-wrap"><table><thead><tr>' + "".join(f"<th scope=\"col\">{inline(c)}</th>" for c in head) +
                       "</tr></thead><tbody>" + "".join("<tr>" + "".join(f"<td>{inline(c)}</td>" for c in r) + "</tr>" for r in body) +
                       "</tbody></table></div>")
            continue
        if re.match(r"- ", line):
            items = []
            while i < len(lines) and lines[i].startswith("- "):
                items.append(lines[i][2:]); i += 1
            out.append("<ul>" + "".join(f"<li>{inline(x)}</li>" for x in items) + "</ul>")
            continue
        m = re.match(r"(\d+)\. ", line)
        if m:
            start, items = int(m.group(1)), []
            while i < len(lines) and re.match(r"\d+\. ", lines[i]):
                items.append(re.sub(r"^\d+\. ", "", lines[i])); i += 1
            attr = f' start="{start}"' if start != 1 else ""
            out.append(f"<ol{attr}>" + "".join(f"<li>{inline(x)}</li>" for x in items) + "</ol>")
            continue
        para = []
        while i < len(lines) and lines[i].strip() and not re.match(r"(#{2,3} |- |\d+\. |\|)", lines[i]):
            para.append(lines[i].strip()); i += 1
        text = " ".join(para)
        cls = ' class="note"' if text.startswith("*") and text.endswith("*") else ""
        out.append(f"<p{cls}>{inline(text)}</p>")
    return "\n".join(out)


def build(page, waitlist_form, site):
    """Writes blog/index.html and one page per post. Returns [(path, title, description)]."""
    posts = []
    for name in sorted(os.listdir(BLOG_DIR)):
        if not name.endswith(".md"):
            continue
        meta, lines = parse(os.path.join(BLOG_DIR, name))
        path = meta["slug"]                       # e.g. /blog/healthy-snacks-for-work-and-kids
        posts.append((meta, lines, path))

    os.makedirs(os.path.join(page.__globals__["OUT"], "blog"), exist_ok=True)
    out = []
    for meta, lines, path in posts:
        slug = path.rsplit("/", 1)[-1]
        minutes = max(1, round(meta["words"] / 230))
        cta = f'''<aside class="post-cta" aria-label="Join the ZeroJunk waiting list">
  <img src="/assets/icon.svg" alt="" width="56" height="56">
  <div>
    <h2>Scan it before you buy it</h2>
    <p>ZeroJunk scores any barcode Good, Bad or Ugly and shows every seed oil, dye and additive. The iPhone app is coming soon.</p>
    {waitlist_form("blog-" + slug[:30])}
  </div>
</aside>'''
        others = "".join(f'<li><a href="{p}">{html.escape(m["title"])}</a></li>' for m, _, p in posts if p != path)
        ld = json.dumps({
            "@context": "https://schema.org", "@type": "BlogPosting", "headline": meta["title"],
            "description": meta.get("meta_description", ""), "datePublished": PUBLISHED, "dateModified": PUBLISHED,
            "author": {"@type": "Organization", "name": "ZeroJunk"},
            "publisher": {"@type": "Organization", "name": "ZeroJunk", "logo": {"@type": "ImageObject", "url": site + "/assets/icon.svg"}},
            "mainEntityOfPage": site + path,
        })
        body = f'''
<article class="page post"><div class="narrow">
<nav class="crumbs" aria-label="Breadcrumb"><a href="/blog/">Blog</a></nav>
<h1>{inline(meta["title"])}</h1>
<p class="post-meta">By the ZeroJunk team · <time datetime="{PUBLISHED}">{PUBLISHED_TEXT}</time> · {minutes} min read</p>
{to_html(lines, cta)}
<section class="more-posts" aria-labelledby="more-{slug}">
  <h2 id="more-{slug}">More from the blog</h2>
  <ul>{others}</ul>
</section>
</div></article>
<script type="application/ld+json">{ld}</script>
'''
        page(f"blog/{slug}.html", f'{meta["title"]} · ZeroJunk', meta.get("meta_description", ""), path, "blog", body)
        out.append((path, meta["title"], meta.get("meta_description", ""), minutes))

    cards = "\n".join(f'''    <article class="card post-card">
      <h2><a href="{p}">{html.escape(t)}</a></h2>
      <p>{html.escape(d)}</p>
      <p class="post-meta">{m} min read</p>
    </article>''' for p, t, d, m in out)
    index = f'''
<div class="page"><div class="container">
<div class="section-head" style="text-align:left;margin-inline:0">
  <h1>The ZeroJunk blog</h1>
  <p>Plain-English guides to reading food labels: seed oils, added sugar, dyes and the snacks and cereals worth buying.</p>
</div>
<div class="grid-3">
{cards}
</div>
</div></div>
'''
    page("blog/index.html", "Blog: healthy food label guides · ZeroJunk",
         "Plain-English guides to food labels: is sunflower oil bad for you, healthy snacks for work and kids, and how to find a healthy cereal.",
         "/blog/", "blog", index)
    return out
