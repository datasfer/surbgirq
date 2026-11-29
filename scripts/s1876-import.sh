#!/usr/bin/env bash

export S1876=./scriptures/bible/ru/s1876

export SCRIPTURES=./scriptures
export HEADERS=./scriptures/headers

neo4j-admin database import full \
    --verbose \
    --id-type STRING \
    --delimiter ";" \
    --array-delimiter "|" \
    --multiline-fields=true \
    --nodes=Scripture="$SCRIPTURES/scriptures.csv" \
    --nodes="$SCRIPTURES/translations.csv" \
    --nodes="$SCRIPTURES/testaments.csv" \
    --nodes="$SCRIPTURES/divisions.csv" \
    --nodes="$SCRIPTURES/commentaries.csv" \
    --nodes=Book="$SCRIPTURES/books.csv" \
    --nodes=Chapter="$HEADERS/chapter_header.csv,$S1876/.*_chapters.csv" \
    --nodes=Section="$HEADERS/section_header.csv,$S1876/.*_sections.csv" \
    --nodes=Verse="$HEADERS/verse_header.csv,$S1876/.*_verses.csv" \
    --nodes=Word="$HEADERS/word_header.csv,$S1876/.*_words.csv" \
    --nodes="$HEADERS/footnote_header.csv,$S1876/refs/.*_footnotes.csv" \
    --relationships=CONTAINS="$HEADERS/book_chapter_header.csv,$SCRIPTURES/BookChapterRel.csv" \
    --relationships=CONTAINS="$HEADERS/chapter_section_header.csv,$S1876/.*_ChapterSectionRel.csv" \
    --relationships=CONTAINS="$HEADERS/chapter_verse_header.csv,$S1876/.*_ChapterVerseRel.csv" \
    --relationships=CONTAINS="$HEADERS/verse_word_header.csv,$S1876/.*_VerseWordRel.csv" \
    --relationships="$HEADERS/word_footnote_header.csv,$S1876/refs/.*_word_footnote.csv" \
    --relationships="$HEADERS/verse_footnote_header.csv,$S1876/refs/.*_verse_footnote.csv" \
    --relationships="$SCRIPTURES/scriptureRel.csv" \
    s1876.graph
    
