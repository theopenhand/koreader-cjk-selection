# KOReader CJK character-level selection

A KOReader user patch that allows selecting a **single CJK character** for
dictionary lookup in `TextBoxWidget` popups.

## The problem

Holding on Japanese, Chinese, or Korean text in a KOReader popup always
selects at least two characters. You cannot isolate one. For Japanese that
makes single-kanji lookups — 母, 光, 星, 空 — effectively impossible, which
matters a great deal when reading with a dictionary.

Reported upstream as [koreader#12701][12701] ("a long-standing issue for
Chinese users") and, for Japanese specifically, [koreader#8270][8270]. Both
are open with no fix.

## The cause

`TextBoxWidget:getXtextHighlightIndices()` resolves your touch points to
character indices correctly, then hands them to native code for word-boundary
snapping:

```lua
local word_start_idx, word_end_idx =
    self._xtext:getSelectedWordIndices(sel_start_idx, sel_end_idx, 50)
```

`getSelectedWordIndices` lives in `xtext.cpp` and uses libunibreak's
wordbreak support. For Latin scripts this is what makes a tap select a whole
word. For CJK it cannot resolve a span shorter than two characters — so the
snapping, not the touch handling, is what sets the floor.

Because it is compiled C++, it cannot be changed from Lua. The Lua method
that *calls* it can be.

## What the patch does

Overrides `getXtextHighlightIndices` to skip word-boundary snapping **only**
when the selection begins on a CJK character (tested with `util.isCJKChar`),
returning the literal character range instead. Every other case — including
all Latin text — delegates to the original function, so word selection there
is unchanged. The index computation is wrapped in `pcall`, falling back to
original behaviour if anything unexpected occurs.

## Scope

Applies to `TextBoxWidget`, which backs dictionary popups, the file browser,
and plugin text windows — including the OCR overlay of the
[mokuro reader plugin][mokuro], which is what prompted this.

It does **not** affect in-document text selection, which uses a different
code path in the reader.

Multi-character CJK selection also becomes literal: drag across three
characters and you get exactly those three, with no snapping. Since the
snapping is the broken part, that is arguably the point, but it is a
behaviour change beyond the single-character case.

## Install

1. Copy `2-cjk-char-selection.lua` into KOReader's `patches/` folder,
   creating it if it does not exist:
   - Kobo: `.adds/koreader/patches/`
   - Kindle: `koreader/patches/`
   - Android: `koreader/patches/` on the SD card
2. Restart KOReader.

To revert, delete the file and restart. See the [user patches wiki][patches]
for how the mechanism works.

## Caveats

- **Lightly tested.** Written against KOReader v2026.07.1 and verified on a
  Kobo Libra Colour with Japanese text. Not tested on other versions,
  platforms, or with Chinese or Korean, though the mechanism is script-
  agnostic.
- **Touches internals with no stability guarantee.** A KOReader update can
  change or remove `getXtextHighlightIndices` and silently break this. If
  text selection starts behaving oddly after an update, delete the patch
  first, then report.
- **Not an upstream fix.** It works around the snapping rather than teaching
  libunibreak about CJK word boundaries. A proper fix belongs in
  `xtext.cpp`, and would likely want to be configurable.

[12701]: https://github.com/koreader/koreader/issues/12701
[8270]: https://github.com/koreader/koreader/issues/8270
[patches]: https://github.com/koreader/koreader/wiki/User-patches
[mokuro]: https://github.com/Magyarapointe/mokuroreader-koreader
