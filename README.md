# KOReader CJK character-level selection

A KOReader user patch that lets you select a **single CJK character** for
dictionary lookup.

## Why I made this

KOReader won't let you select just one kanji. Hold on Japanese text in a
dictionary popup and you always get at least two characters — you can't
isolate one.

I read Japanese manga on a Kobo with the [mokuro reader plugin][mokuro], and
a lot of what I want to look up is a single kanji: 母, 光, 星, 空. Those
lookups just don't work, because the selection always drags in a neighbour.
So I patched it.

This scratches my specific itch — using the dictionary on single characters.
It may well be useful for Chinese, Korean, or anything else where characters
carry meaning on their own, since the fix isn't Japanese-specific. I haven't
tested those.

The underlying problem is reported upstream as [koreader#12701][12701] (from
a Chinese user, describing it as long-standing) and [koreader#8270][8270] for
Japanese. Both are open, neither has a fix.

## What causes it

`TextBoxWidget:getXtextHighlightIndices()` works out your touch points
correctly, then hands them off for word-boundary snapping:

```lua
local word_start_idx, word_end_idx =
    self._xtext:getSelectedWordIndices(sel_start_idx, sel_end_idx, 50)
```

That function is in `xtext.cpp` and uses libunibreak's wordbreak support. For
Latin text it's what makes a tap grab the whole word. For CJK it can't
resolve anything shorter than two characters — so the snapping is what sets
the floor, not the touch handling.

It's compiled C++, so you can't change it from Lua. But the Lua method that
calls it, you can.

## What the patch does

Skips the word-boundary snapping **only** when your selection starts on a CJK
character, and returns the literal character range instead. Everything else,
including all Latin text, goes through the original function untouched. The
whole thing is wrapped in `pcall` so it falls back to stock behaviour if
anything unexpected happens.

Side effect: multi-character CJK selection becomes literal too. Drag across
three characters, get exactly those three, no snapping. For me that's an
improvement, since the snapping was the broken part.

## Install

1. Copy `2-cjk-char-selection.lua` into KOReader's `patches/` folder, making
   it if it isn't there:
   - Kobo: `.adds/koreader/patches/`
   - Kindle: `koreader/patches/`
   - Android: `koreader/patches/` on the SD card
2. Restart KOReader.

Delete the file and restart to revert. See the [user patches wiki][patches]
for how the mechanism works generally.

## Fair warning

I wrote this for myself and it does what I needed. I have **not** tested it
broadly.

It applies to `TextBoxWidget`, which also backs dictionary popups, the file
browser, and other plugin text windows — so it touches more than just my
manga reader. It does not affect in-document text selection, which goes
through a different code path.

Written against KOReader v2026.07.1 on a Kobo Libra Colour. Patches hook
internals with no stability guarantee, so a KOReader update could change
`getXtextHighlightIndices` and break this — if selection starts acting
strange after you update, pull the patch out first before reporting anything
upstream.

If it breaks something for you, that's on you, not me. Deleting the file
undoes it.

[12701]: https://github.com/koreader/koreader/issues/12701
[8270]: https://github.com/koreader/koreader/issues/8270
[patches]: https://github.com/koreader/koreader/wiki/User-patches
[mokuro]: https://github.com/Magyarapointe/mokuroreader-koreader
