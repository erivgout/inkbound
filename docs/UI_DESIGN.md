# Inkbound interface: design system

The interface is a **bound chronicle on a bookcloth desk**. Everything you touch is a paper object from the game's world: slips, hang-tags, stamps, folder tabs, wax seals, ink gauges. Code: `scripts/ui/`.

## Tokens (`scripts/ui/tok.gd`)
| Name | Hex | Role |
|---|---|---|
| CLOTH | `#1b2531` | the desk, dark plates, ink-style buttons |
| VELLUM / VELLUM_HI / VELLUM_LO | `#ece4cc` `#f6f0dc` `#d6ccaa` | paper: pages, slips, recessed wells |
| KRAFT | `#b0804f` | folder tabs |
| SEAL | `#b8332b` | the primary action, danger, selection stitching |
| VERDI | `#2f7566` | your side, progress, owned / equipped |
| BRASS | `#d8a63c` | gold, stars, charge |
| INDIGO | `#4a74b8` | ink (the battle resource), nothing else |
| INK / INK_SOFT | `#232a30` `#565a52` | text on paper; MIST `#c3cad0` on cloth |

Type: **IM Fell English** (SIL OFL) for titles and flavour (roman and italic, sentence case); **Atkinson Hyperlegible** (SIL OFL) regular and bold for everything functional. Never print numerals in Fell (its 1 reads as I). Scale: 48 / 36 / 26 / 20 / 17 / 16 (play floor) / 15 / 13 (absolute floor). Licences are in `assets/fonts/`.

## Principles
1. One memorable thing: the paper cut. Slips and buttons have two snipped corners, a hard offset shadow that collapses when pressed, and an ink outline. Nothing is a rounded card.
2. State is never colour alone: selected = stitching, locked / disabled = hatching, owned = stamp or check, cooling down = a hatched sweep plus seconds. Hatching never runs behind words: a busy button sets its label, cost and blocker on a solid plate at full contrast (ink on vellum, vellum on cloth), and a locked slip is hatched as a frame around clear paper. A label laid over a button as a separate node is covered by listing its rect in the button's `plates`.
3. Words are sentence case; stamps and badges are the only capitalised-style marks. No arrows in buttons, no numbering unless it is a sequence, no slash-joined strings. This covers the strings the simulation produces too (encounter warnings, boss states, coaching lines, "what is new" notes): urgency comes from the red banner and its icon, never from capitals. Ability and foe names stay proper nouns.
4. Navigation: a side rail of index tabs (Camp, Campaign, Armory, Modes, Chronicle, Records) keeps the bottom free for thumbs; Camp offers one-tap "March" to the next stage.
5. In battle there are no slabs: gauges, cards and seals float over the field; telegraphs stay clear.
6. Motion answers an action (press, purchase pulse, stamp thump, page settle, reward reveal); one ambient pulse per screen; all decorative motion honours Reduced effects (`UI.reduced()`).
7. Sizes: >= 56 px tap targets, >= 96 px primary battle controls, side margin 36 px.

## Building a screen
```gdscript
var rect = UI.frame(g, "Title", "armory", "one-line hint")   # rail, title, gold, help/settings
UI.box(g.ui, rect, "page")                                    # page | slip | plate | tag | ribbon | stamp | stars | icon | seat | rule
UI.label(parent, "Text", Rect2(...), T.T_BODY, T.INK, "body") # roles: display italic body bold
UI.button(parent, "Equip", Rect2(...), callable, "verdi", {icon = "check", price = 120, sub = "Need 40 more", snd = "equip"})
UI.gauge(parent, rect, T.VERDI, "tower").set_value(frac, "text")
g.make_modal("Title", "sub", Vector2(w, h), "icon")           # returns {sheet, rect}: add contents to sheet inside rect
```
Text on a plate or a locked slip is never softer than INK / VELLUM_HI. A drop glyph always means ink and is always indigo (`UI.icon` and buttons enforce it). Icons are drawn in `ui_icons.gd`; add a name to `NAMES` and a `match` arm. Screens live in `menus.gd`, `army.gd`, `battle_hud.gd`, `chronicle_screen.gd`, `rush_screen.gd`. Set `snd` on buttons ("tab", "page", "back", "confirm", "equip", "tap", "none"); `audio.ui_tap` honours it.
