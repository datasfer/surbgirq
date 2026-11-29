# The data pipeline

How Bible texts become the Surbgirq graph. The inputs and outputs aren't in this repository (see the README's
[Data](../README.md#data) section); the commands show how the author ran each stage, with the `data/` layout of the time.

The `surbgirq-shell` package, which holds these executables, is back in the build since November 2026. Each program reads
and writes UTF-8 with LF line endings, whatever the locale and the platform.

```text
HTML (saved pages, e-book XHTML, pages made by the conversion notebooks)
  └─ html-scraper ............ YAML, one file per chapter
       └─ surbgirq-shell ..... CSV files for neo4j-admin (nodes and relationships)
            └─ scripts/*.sh .. a Neo4j database (neo4j-import.md)
Theographic Bible Metadata (CSV)
  └─ theographic ............. the KJV, people, places, events, years, Easton's dictionary (CSV)
The word list (forms, roots, grammar tags, English glosses)
  └─ surbgirq-shell .......... Armat (root) and Token (word form) CSVs
```

All the code is in `surbgirq-shell` (`src/Surbgirq/Shell/…` and `app/…`).

## 1. HTML → YAML: `html-scraper`

```bash
stack exec -- html-scraper (--v1805 | --e1994 | --z1805 | --ar94) (--yaml | --json | --csv) -i <html folder> -o <output folder>
stack exec -- html-scraper --v1805 --yaml -i ./data/html/v1805 -o ./data/yaml      # example
```

| Scraper (`Scraper/Scalpel/…`) | Input | Output folder |
|---|---|---|
| `BibleScraper.parseE1994BibleHtml` | the 1994 Etchmiadzin text in qahana.am-style HTML (`p.Body-Text`, `span.Numeral`, footnotes) | `bible/am/e1994` |
| `GrabarBibleScraper.parseGrabarBibleHtml` | Zohrab 1805 from the e-book's XHTML | `bible/am/v1805` |
| `JupyterHtml.ZohrapScraper` | HTML written by the conversion notebooks (`p.verse-text`): Zohrab with variant notes, and the 1994 text from another source | `bible/am/z1805`, `bible/am/ar94`, `bible/am/e1994-J` |
| `Narek.XeranyanScraper` | Narek in Kheranyan's translation | `narek/am/<file>/<chapter>.yaml` (run from GHCi) |

Known bugs: `--z1805` runs the v1805 parser, and `--json`/`--csv` still write YAML.

Since November 2026 the graph's E1994 and v1805 don't come from these scrapers. The private Python pipeline makes each
from its EPUB into `bible/am/e1994` and `bible/am/v1805` (`theodata/e1994-books.yaml`, `theodata/v1805-books.yaml`), in
a newer YAML format that `--bible --csv` can't read yet. So don't run `--e1994` or `--v1805` into those folders: it
would overwrite the YAML there.

`theodata/v1805-books.yaml` lists every book Zohrab prints with verse numbers, all 77 of them, each with its real chapter
count and its title as Zohrab prints it. The books that were already listed (the New Testament, Genesis, Exodus) keep
their folders; the other 46 of the Bible's 75 take the folder names of E1994's list. The two of his appendix, 3 Ezra and
3 Corinthians, are in `Girq` too since November 2026 (`Ezra3` and `Corinthians3`, after `Revelation`): the list has them
after Ezekiel and after Revelation, in the folders `Appendix/2Esd` and `Appendix/3Cor`, so they reach the graph like the
others.

The Russian Synodal (1876), translation `s1876-T` (v1's `SinodalT`; its ID was `sinodal-T`), comes from the same private
pipeline since November 2026: from the text of the Russian Bible Guide, a 1995 program, into `bible/ru/s1876`.
`theodata/s1876-books.yaml` lists the program's 77 books in its order, with its own names (`title` the full name,
`microName` its abbreviation) and the books register's IDs (`shortName`, and the folders `Old/<ID>` and `New/<ID>`); it
has no `dialect`, which is optional since then, as Russian is neither Grabar nor Ashxarhabar. One of its books is in no
Armenian text: the Letter of Jeremiah, `Girq`'s `EpistleJeremiah` (after `Corinthians3`). The Synodal names Ezra's books
the other way round from the Armenian order (its «Ездра» is `Ezra2`, canonical Ezra; its «2 Ездры» is `Ezra1`, the
Greek 1 Esdras), and `GirqAbbr` follows it. It prints verses with a letter after a number (2 Chronicles 36:23а–м, the
Prayer of Manasseh; Esther's Greek additions): in the CSV such a verse has the number it follows, and its `ref` tells it
apart (`s1876:2Chr.36.23a`).

The scrapers cut the verse numbers' `<span>`s, the footnote links (`<a>`) and `<div>` elements out of each paragraph with
`Scraper/Tags.hs`. It gives exactly what the PCRE patterns it replaced in November 2026 gave, quirks included (for
example, an element ends at the first closing tag, and only if that tag is on the same line; its comments list them all),
so the YAML doesn't change.

## 2. YAML → CSV: `surbgirq-shell`

```bash
stack exec -- surbgirq-shell (--bible | --narek) (--cypher | --csv) -c <config> -i <yaml folder> -o <output folder>
stack exec -- surbgirq-shell --bible --csv -c ./theodata/corpora.conf -i ./data/yaml -o ./data/csv      # example
```

- **`theodata/corpora.conf`** says what to convert: the scriptures (the YAML folders and their book lists) and the
  translations' metadata files.
- **`theodata/*-translation.yaml`:** per translation: ID, name, year, language, dialect, spelling, translators, description.
- **`theodata/*-books.yaml`:** per translation: each book's name, abbreviations, title, order, chapter count,
  testament, language, dialect (optional: an Armenian text's Grabar or Ashxarhabar) and input file.
- **`theodata/books.tsv`:** the books register's identity table, one row per book the project knows. Those are the 76
  books we support (Girq's 75 and the Synodal's Letter of Jeremiah, `EpJer`), Zohrab's five appendix pieces and Narek.
  Each row has the book's OSIS code, its `Girq` name (all but the three appendix pieces Zohrab prints without verse
  numbers), its order, testament, division and English name, and its scope (`supported`, `appendix` or `outside`) with
  the reason.
  No program here reads it yet. The data pipeline's books register counts each text's chapters and verses against it
  and checks the books lists and `Girq` against it; the bot's table of book names will be made from it later.
- **`--cypher`** writes Cypher statements instead (the older model of `surbgirq-db`); the import uses the CSVs.

## 3. The KJV and Theographic: `theographic`

```bash
stack exec -- theographic --csv -i ./data/theodata/CSV -o ./data/csv      # --json isn't implemented
```

It reads [Theographic Bible Metadata](https://github.com/robertrouse/theographic-bible-metadata) and writes the KJV layer:
books, chapters, verses, people, places, events, years, people groups and Easton's dictionary entries, with their links.
The converters write CSV by string interpolation, with no escaping, so a `"` in a text or a `;` in an unquoted field would
break a row.

## 4. The lexicon

- **`Store.Neo4j.wordFormsCSV`** turns `wordForms.txt` into `armats.csv`, `wordForms.csv` and `WordArmatRel.csv` for the
  `Armat` → `Token` part of the graph.
- Until November 2026 `surbgirq-sqlite` also copied the word list and `engLemmas.txt` into SQLite (`db/ban.sqlite`), for
  the dead `surbgirq-service` only; it's gone, with the `selda` library it needed.

The word list itself isn't public ([data-sources.md](data-sources.md)).

## 5. Import

See [neo4j-import.md](neo4j-import.md) and [scripts/README.md](../scripts/README.md).

## The graph model

- **Text:** `Translation` → `Book` → `Chapter` → `Section` → `Verse` → `Word` (`Capitalized:Word` too), all linked by
  `CONTAINS`; `Verse` -`REF_FOOTNOTE`→ `Footnote`. Also `Testament`, `Division` and `Commentary` (Easton's).
  - IDs: `bookID` = short name + translation + order; `chapterID` = `bookID-n`; `verseID` = `chapterID.order`; `wordID`
    carries a 6-character hash of its verse.
- **Lexicon:** `Armat` (root) -`ARMAT`→ `Token` (word form).
- **KJV layer (Theographic):** `Verse` -`MENTIONS`→ `Person`, `Place`; -`DESCRIBES`→ `Event`; `OCCURRED_IN`, `BORN_IN`,
  `DIED_IN` → `Year`; Easton's entries.
- **The older model** (`surbgirq-db`, `--cypher`): `HAS_CH`, `HAS_SEC`, `HAS_VERSE`, `HAS_WORD`, `FIRST_WORD`, `NEXT`, `REF_TO`,
  `YOUTUBE_REF`.

## Adding a new book (the author's steps)

1. Add the translation to the translations YAML in `theodata/`.
2. Add the book to the books YAML.
3. Add a data constructor for it to `Girq` (`surbgirq-types`), with its abbreviations.
4. Scrape its HTML into YAML (`html-scraper`), then convert the YAML into CSV (`surbgirq-shell`).
5. Add it to the import script.
6. Import inside the Neo4j container: `docker exec -it neo bash`, then `bash all-import.sh` in the CSV folder.
