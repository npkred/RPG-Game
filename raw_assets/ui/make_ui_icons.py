"""Draws the icons of the HERO screen (the Tab screen) and the pause menu.

Run from the project folder:  python3 raw_assets/ui/make_ui_icons.py

Each icon is 10 x 10 like the others in assets/ui/icons/, with the same dark
outline, and is drawn from a little picture made of letters (one letter per
pixel, "." is see-through).

  The tabs of the HERO screen (src/ui/menus/hero_screen.gd):
    icon_tab_hero.png      Hydra's head (also the CHARACTER line of the
                           pause menu)
    icon_tab_items.png     a leather backpack (also the ITEMS line)
    icon_tab_upgrades.png  a green arrow pointing up, with a sparkle
    icon_tab_fish.png      a blue fish
  The lines of the pause menu (src/ui/menus/pause_menu.gd):
    icon_menu_resume.png    a green play arrow
    icon_menu_map.png       a folded map with a red path and an X
    icon_menu_quests.png    a scroll with writing
    icon_menu_creatures.png the crystal walker's diamond head, its core glowing
    icon_menu_feats.png     a golden cup
    icon_menu_options.png   a grey cog
    icon_menu_controls.png  a gamepad
    icon_menu_quit.png      a door with an arrow going out
    icon_menu_back.png      a green arrow pointing back (BACK lines)
  The lines of the OPTIONS page (src/ui/menus/options_menu.gd):
    icon_opt_music.png      two notes
    icon_opt_sounds.png     a loudspeaker
    icon_opt_screen.png     a screen with its corners marked (FULL SCREEN)
    icon_opt_shake.png      a shaking box (SCREEN SHAKE)
    icon_opt_blood.png      a drop of blood
    icon_opt_numbers.png    a 12 (DAMAGE NUMBERS)
    icon_opt_text.png       a speech bubble (TEXT SPEED)
    icon_opt_flash.png      a bolt of lightning (FLASHING)
    icon_opt_shadow.png     a post in the sun with its shadow (SHADOWS)
  The QUESTS page of the HERO screen (src/ui/menus/quests_page.gd):
    icon_quest_main.png    a golden crown (the main quest)
    icon_quest_side.png    a note with a red "!" (a side quest)
    icon_quest_done.png    a green tick (a finished quest)
    icon_secret.png        a little treasure chest (the secrets found)
  The rows of the Controls menu (src/ui/menus/controls_menu.gd), besides
  the sword, bow, bombs and backpack:
    icon_ctl_up.png        a blue arrow up (icon_ctl_down, icon_ctl_left
                           and icon_ctl_right are the same arrow turned)
    icon_ctl_jump.png      a green arrow going up off the ground
    icon_ctl_dash.png      two yellow arrowheads, as for "fast"
    icon_ctl_pause.png     two grey bars
  Small pictures on the HERO screen:
    icon_clock.png         the time played
    icon_skull.png         the foes defeated
    icon_star.png          the level and experience
    icon_gem.png           the points to spend on stats
"""

from pathlib import Path

from PIL import Image

OUT = Path("assets/ui/icons")

COLORS = {
    "O": (22, 16, 38, 255),  # outline
    # Hydra: blue hair, skin, slash marks on the cheeks, the dark gunmetal
    # shoulder plate
    "H": (72, 136, 232, 255),
    "h": (28, 66, 148, 255),
    "S": (248, 206, 170, 255),
    "s": (206, 150, 122, 255),
    "x": (128, 62, 84, 255),
    "C": (90, 96, 130, 255),
    "c": (58, 60, 88, 255),
    # leather and gold
    "B": (182, 122, 70, 255),
    "b": (126, 80, 44, 255),
    "Y": (252, 210, 76, 255),
    "y": (196, 136, 34, 255),
    "W": (246, 244, 236, 255),
    # green
    "L": (200, 255, 190, 255),
    "G": (104, 222, 112, 255),
    "g": (44, 146, 70, 255),
    # water blue
    "F": (110, 176, 238, 255),
    "f": (54, 104, 182, 255),
    "e": (190, 226, 255, 255),
    # parchment and red
    "P": (238, 218, 168, 255),
    "p": (190, 160, 110, 255),
    "R": (214, 58, 52, 255),
    "r": (140, 28, 36, 255),
    # grey metal
    "M": (170, 176, 196, 255),
    "m": (104, 110, 134, 255),
    # door wood
    "D": (150, 96, 56, 255),
    "d": (104, 64, 38, 255),
    # crystal pink (the crystal walker)
    "Q": (255, 196, 232, 255),
    "q": (200, 80, 154, 255),
    "u": (112, 36, 102, 255),
    # bone
    "K": (234, 228, 208, 255),
    "k": (170, 160, 140, 255),
}

ICONS = {
    "icon_tab_hero": [
        ".O.O.OO.O.",
        "OHOHOHHOHO",
        "OHHHHHHHhO",
        "OHSSHHSShO",
        "OSSOSSOSSO",
        ".OxSSSSxO.",
        "..OssssO..",
        ".OCCOOCCO.",
        "OCCcCCcCCO",
        "OOOOOOOOOO",
    ],
    "icon_tab_items": [
        "...OOOO...",
        "..OO..OO..",
        ".OOOOOOOO.",
        "OBBBBBBBBO",
        "ObBOOOOBbO",
        "ObBOYYOBbO",
        "ObBOOOOBbO",
        "ObBBBBBBbO",
        "ObbbbbbbbO",
        ".OOOOOOOO.",
    ],
    "icon_tab_upgrades": [
        "....OO..Y.",
        "...OLGOYWY",
        "..OLGGGOY.",
        ".OLGGGGGO.",
        "OOOOGgOOOO",
        "...OGgO...",
        "...OGgO...",
        "...OGgO...",
        "...OGgO...",
        "...OOOO...",
    ],
    "icon_tab_fish": [
        "..........",
        "....OOOO..",
        "O..OeeFFO.",
        "OO.OFFFFOO",
        "OFOFFFFOFO",
        "OfOFFFFFFO",
        "OO.OfffffO",
        "O..OffffO.",
        "....OOOO..",
        "..........",
    ],
    "icon_menu_resume": [
        ".OO.......",
        ".OLO......",
        ".OLGO.....",
        ".OLGGO....",
        ".OLGGGO...",
        ".OGGGgO...",
        ".OGGgO....",
        ".OGgO.....",
        ".OgO......",
        ".OO.......",
    ],
    "icon_menu_map": [
        "OOOOOOOOOO",
        "OPPpPPRpRO",
        "OPPpPPpRPO",
        "OPPpPPRpRO",
        "OPPpPRpPPO",
        "OPPpRPpPPO",
        "OPRRPPpPPO",
        "ORPpPPpPPO",
        "OPPpPPpPPO",
        "OOOOOOOOOO",
    ],
    "icon_menu_quests": [
        ".OOOOOOOO.",
        "OppppppppO",
        ".OPPPPPPO.",
        ".OPbbbbPO.",
        ".OPPPPPPO.",
        ".OPbbbPPO.",
        ".OPPPPPPO.",
        ".OPbbbbPO.",
        "OppppppppO",
        ".OOOOOOOO.",
    ],
    "icon_menu_creatures": [
        "....OO....",
        "...OQqO...",
        "..OQQqqO..",
        ".OQQQqqqO.",
        "OQQQeqqquO",
        "OQQQQquuuO",
        ".OQQQuuuO.",
        "..OQQuuO..",
        "...OQuO...",
        "....OO....",
    ],
    "icon_menu_feats": [
        "OOOOOOOOOO",
        "OYOWYYYOYO",
        "OYOWYYYOYO",
        ".OOYYYyOO.",
        "..OYYYyO..",
        "...OYyO...",
        "....OO....",
        "...OYyO...",
        "..OyyyyO..",
        "..OOOOOO..",
    ],
    "icon_menu_options": [
        "...OOOO...",
        ".O.OMMO.O.",
        "OMOMMMMOMO",
        ".OMMOOMMO.",
        "OMMO..OmmO",
        "OMMO..OmmO",
        ".OMmOOmmO.",
        "OmOmmmmOmO",
        ".O.OmmO.O.",
        "...OOOO...",
    ],
    "icon_menu_controls": [
        "..........",
        ".OOOOOOOO.",
        "OMMMMMMMMO",
        "OMOMMMMRMO",
        "OOOOMMRMRO",
        "OMOMMMMRMO",
        "OMMMMMMMMO",
        "OmmOOOOmmO",
        ".OO....OO.",
        "..........",
    ],
    "icon_menu_quit": [
        "OOOOOO....",
        "ODDDDO....",
        "ODddDO.O..",
        "ODDDDOOGO.",
        "ODDYDGGGGO",
        "ODDDDOOgO.",
        "ODddDO.O..",
        "ODDDDO....",
        "ODDDDO....",
        "OOOOOO....",
    ],
    "icon_menu_back": [
        "..........",
        "...OO.....",
        "..OLO.....",
        ".OLGOOOOO.",
        "OLGGGGGGGO",
        "OgGGGGGGgO",
        ".OgGOOOOO.",
        "..OgO.....",
        "...OO.....",
        "..........",
    ],
    "icon_opt_music": [
        "..OOOOOOO.",
        "..OYYYYYYO",
        "..OYOOOOYO",
        "..OYO..OYO",
        "..OYO..OYO",
        "OOOYOOOOYO",
        "OYYYOYYYYO",
        "OYYyOYYYyO",
        ".OOO.OOOO.",
        "..........",
    ],
    "icon_opt_sounds": [
        "..........",
        "....OO.e..",
        "...OMO..e.",
        "OOOMMOe..e",
        "OMMMMO.e.e",
        "OmmmmO.e.e",
        "OOOmmOe..e",
        "...OmO..e.",
        "....OO.e..",
        "..........",
    ],
    "icon_opt_screen": [
        "..........",
        "OOOOOOOOOO",
        "OWWffffWWO",
        "OWffffffWO",
        "OffffffffO",
        "OWffffffWO",
        "OWWffffWWO",
        "OOOOOOOOOO",
        "...OMMO...",
        "..OOOOOO..",
    ],
    "icon_opt_shake": [
        "..OOOOOO..",
        "W.OMMMMO.W",
        "W.OMmmMO.W",
        "..OMmmMO..",
        "W.OMMMMO.W",
        "W.OMmmMO.W",
        "..OMmmMO..",
        "W.OMMMMO.W",
        "W.OmmmmO.W",
        "..OOOOOO..",
    ],
    "icon_opt_blood": [
        "....OO....",
        "...ORRO...",
        "...ORRO...",
        "..ORRRRO..",
        ".ORWRRRRO.",
        ".ORWRRRRO.",
        ".ORRRRRrO.",
        ".ORRRRrrO.",
        "..ORrrrO..",
        "...OOOO...",
    ],
    "icon_opt_numbers": [
        "..........",
        "OOOOOOOOO.",
        "OYYOOYYYO.",
        "OOYOOOOYO.",
        ".OYOOYYYO.",
        "OOYOOYOOO.",
        "OYYYOYYYO.",
        "OOOOOOOOO.",
        "..........",
        "..........",
    ],
    "icon_opt_text": [
        ".OOOOOOOO.",
        "OWWWWWWWWO",
        "OWmmmmmWWO",
        "OWWWWWWWWO",
        "OWmmmmWWWO",
        "OWWWWWWWWO",
        ".OOWOOOOO.",
        "..OWO.....",
        "..OO......",
        "..........",
    ],
    "icon_opt_flash": [
        ".....OOOO.",
        "....OYYYO.",
        "...OYYYO..",
        "..OYYYOOO.",
        ".OYYYYYYO.",
        ".OOOOYYO..",
        "...OYYO...",
        "...OYO....",
        "..OYO.....",
        "..OO......",
    ],
    "icon_opt_shadow": [
        ".Y........",
        "YYY.......",
        ".Y..OO....",
        "...OBbO...",
        "...OBbO...",
        "...OBbO...",
        "GGGOBbOGGG",
        "GGGOOOccGG",
        "GGGGGcccGG",
        "GGGGGGcccG",
    ],
    "icon_quest_main": [
        "....OO....",
        ".O.OWYO.O.",
        "OYOOYYOOYO",
        "OYYOYYOYYO",
        "OYYYYYYYyO",
        "OYRYFFYRyO",
        "OYYYYYYYyO",
        "OyyyyyyyyO",
        "OOOOOOOOOO",
        "..........",
    ],
    "icon_quest_side": [
        ".OOOOOOOO.",
        "OppppppppO",
        ".OPPRRPPO.",
        ".OPPRrPPO.",
        ".OPPRrPPO.",
        ".OPPRrPPO.",
        ".OPPPPPPO.",
        ".OPPRrPPO.",
        "OppppppppO",
        ".OOOOOOOO.",
    ],
    "icon_quest_done": [
        "..........",
        "........OO",
        ".......OLO",
        "OO....OGgO",
        "OLO..OGgO.",
        "OGGOOGgO..",
        ".OGGGgO...",
        "..OGgO....",
        "...OO.....",
        "..........",
    ],
    "icon_secret": [
        "..........",
        ".OOOOOOOO.",
        "OBBBBBBBbO",
        "ObbbbbbbbO",
        "OOOOYYOOOO",
        "OBBBYyBBbO",
        "OBBBOOBBbO",
        "OBBBBBBBbO",
        "OOOOOOOOOO",
        "..........",
    ],
    "icon_ctl_up": [
        "....OO....",
        "...OeFO...",
        "..OeFFfO..",
        ".OeFFFFfO.",
        "OOOOFfOOOO",
        "...OFfO...",
        "...OFfO...",
        "...OFfO...",
        "...OOOO...",
        "..........",
    ],
    "icon_ctl_jump": [
        "....OO....",
        "...OLGO...",
        "..OLGGgO..",
        ".OLGGGGgO.",
        "OOOOGgOOOO",
        "...OGgO...",
        "...OOOO...",
        "OOOOOOOOOO",
        "ODDDDDDDdO",
        "OOOOOOOOOO",
    ],
    "icon_ctl_dash": [
        "..........",
        "OO...OO...",
        "OYO..OYO..",
        "OYYO.OYYO.",
        ".OYYO.OYYO",
        ".OYyO.OYyO",
        "OYyO.OYyO.",
        "OyO..OyO..",
        "OO...OO...",
        "..........",
    ],
    "icon_ctl_pause": [
        "..........",
        "OOOO..OOOO",
        "OWMO..OWMO",
        "OMMO..OMMO",
        "OMMO..OMMO",
        "OMMO..OMMO",
        "OMMO..OMMO",
        "OmmO..OmmO",
        "OOOO..OOOO",
        "..........",
    ],
    "icon_clock": [
        "...OOOO...",
        ".OOWWWWOO.",
        ".OWWWOWWO.",
        "OWWWWOWWWO",
        "OWWWWOWWWO",
        "OWWWWOOOWO",
        "OWWWWWWWWO",
        ".OWWWWWWO.",
        ".OOWWWWOO.",
        "...OOOO...",
    ],
    "icon_skull": [
        "..OOOOOO..",
        ".OKKKKKKO.",
        "OKKKKKKKkO",
        "OKOOKKOOkO",
        "OKOOKKOOkO",
        "OKKKOOKKkO",
        ".OKKKKKkO.",
        "..OKOKOkO.",
        "..OOOOOOO.",
        "..........",
    ],
    "icon_star": [
        "....OO....",
        "...OWYO...",
        "OOOOYYOOOO",
        "OWYYYYYYyO",
        ".OYYYYYyO.",
        "..OYYYyO..",
        ".OYYOOyyO.",
        ".OYO..OyO.",
        ".OO....OO.",
        "..........",
    ],
    "icon_gem": [
        "....OO....",
        "...OWYO...",
        "..OWYYYO..",
        ".OWYYYYyO.",
        "OWYYYYYYyO",
        "OYYYYYYyyO",
        ".OYYYYyyO.",
        "..OYYyyO..",
        "...OyyO...",
        "....OO....",
    ],
}


# The other three move arrows are the arrow up turned.
_UP = ICONS["icon_ctl_up"]
_LEFT = ["".join(row[x] for row in _UP) for x in range(10)]
ICONS["icon_ctl_down"] = _UP[::-1]
ICONS["icon_ctl_left"] = _LEFT
ICONS["icon_ctl_right"] = [row[::-1] for row in _LEFT]


def draw(rows: list[str]) -> Image.Image:
    image = Image.new("RGBA", (10, 10), (0, 0, 0, 0))
    for y, row in enumerate(rows[:10]):
        for x, mark in enumerate(row[:10]):
            if mark in COLORS:
                image.putpixel((x, y), COLORS[mark])
    return image


def main() -> None:
    for name, rows in ICONS.items():
        out = OUT / (name + ".png")
        draw(rows).save(out)
        print("wrote", out)


if __name__ == "__main__":
    main()
