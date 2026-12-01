# 0080 The template widens the label column to fit its labels

Status: accepted (2026-12-01)

Context: The layout estimates the label column's width from the number of characters (04, "Sizes"), and the template draws in whatever font the document or the machine provides (ADRs 0005, 0045). An estimate that fits Helvetica on macOS is too narrow for DejaVu Sans on Linux, where CI draws the committed images: Baris's labels "Kendang lanang" and "Kendang wadon" wrapped onto a second line and ran into the rows below. The column needs one width for both of the template's layers, so the template can't simply let it grow with its contents.

Decision: The template measures every group label, with its subtitle, in the font in use, and makes the label column as wide as the widest of them, or as `sizes.label_width`, whichever is wider. It measures once for the whole figure, so every system has the same column. `label_width` stays in the contract, as the column's least width; the JSON doesn't change. The key-number and row-label columns are still estimated: their labels are short and drawn smaller.

Consequences: A label never wraps because of the font, whatever the machine. Figures drawn with a font wider than the estimate get a wider label column, so some images CI draws change; golden files don't. A figure's label column can no longer be read off its JSON alone.
