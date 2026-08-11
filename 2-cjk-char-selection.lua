-- Character-level selection for CJK text in TextBoxWidget popups.
--
-- Stock behaviour: TextBoxWidget hands the selection to xtext.cpp's
-- getSelectedWordIndices(), which snaps to libunibreak word boundaries. For
-- CJK that snapping cannot resolve a single character, so a hold always
-- yields two or more -- making single-kanji lookups (母, 光, 星) impossible.
-- See https://github.com/koreader/koreader/issues/12701
--
-- This patch bypasses the snapping *only* when the selection starts on a CJK
-- character, returning the literal character range instead. Latin text still
-- goes through the original function, so word selection there is unchanged.
--
-- Affects TextBoxWidget popups (the mokuro OCR overlay, dictionary windows,
-- file browser), not in-document text selection, which uses a different path.
--
-- Remove the file to revert.

local TextBoxWidget = require("ui/widget/textboxwidget")
local logger = require("logger")
local util = require("util")

local orig_getXtextHighlightIndices = TextBoxWidget.getXtextHighlightIndices

TextBoxWidget.getXtextHighlightIndices = function(self, start_x, start_y, end_x, end_y)
    local fallback = function()
        return orig_getXtextHighlightIndices(self, start_x, start_y, end_x, end_y)
    end

    if not self._xtext then
        return fallback()
    end

    local ok, start_idx, end_idx = pcall(function()
        local a = self:getCharPosAtXY(start_x, start_y)
        local b = self:getCharPosAtXY(end_x, end_y)
        if not a or not b then
            return nil, nil
        end
        if a > b then
            a, b = b, a
        end
        -- Both cursor positions past the end: nothing selected.
        if a > #self._xtext then
            return nil, nil
        end
        if b > #self._xtext then
            b = #self._xtext
        end
        return a, b
    end)

    if not ok or not start_idx or not end_idx then
        return fallback()
    end

    local first_char = self._xtext:getText(start_idx, start_idx)
    if not first_char or first_char == "" or not util.isCJKChar(first_char) then
        return fallback()
    end

    logger.dbg("cjk-char-selection: literal range", start_idx, end_idx)
    return start_idx, end_idx
end
