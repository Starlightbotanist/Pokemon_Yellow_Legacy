PokemonLogoJapanGraphics: INCBIN "gfx/title/pokemon_logo_japan.2bpp"
FontGraphics:: INCBIN "gfx/font/font.1bpp"
FontGraphicsEnd::

LoadBattleFontWithLCDOn::
	ld hl, FontGraphics
	ld de, vFont
	ld bc, FontGraphicsEnd - FontGraphics
.copyRow
	di
.waitForVRAM
	ldh a, [rSTAT]
	and %10
	jr nz, .waitForVRAM
	ld a, [hli]
	ld [de], a
	inc de
	ld [de], a
	ei
	inc de
	dec bc
	ld a, b
	or c
	jr nz, .copyRow

	; The experience bar occupies part of the font's tile range.
	ld hl, EXPBarGraphics
	ld de, vChars1 tile $40
	ld bc, EXPBarGraphicsEnd - EXPBarGraphics
	jp CopyMapDataToVRAM

ABTiles: INCBIN "gfx/font/AB.2bpp"

HpBarAndStatusGraphics:: INCBIN "gfx/font/font_battle_extra.2bpp"
HpBarAndStatusGraphicsEnd::

EXPBarGraphics::  INCBIN "gfx/font/exp_bar.2bpp"
EXPBarGraphicsEnd::

BattleHudTiles1: INCBIN "gfx/battle/battle_hud_1.1bpp"
BattleHudTiles1End:
BattleHudTiles2: INCBIN "gfx/battle/battle_hud_2.1bpp"
BattleHudTiles3: INCBIN "gfx/battle/battle_hud_3.1bpp"
BattleHudTiles3End:

NintendoCopyrightLogoGraphics: INCBIN "gfx/splash/copyright.2bpp"

GameFreakLogoGraphics: INCBIN "gfx/title/gamefreak_inc.2bpp"
GameFreakLogoGraphicsEnd:

NineTile: INCBIN "gfx/title/nine.2bpp"

TextBoxGraphics:: INCBIN "gfx/font/font_extra.2bpp"
TextBoxGraphicsEnd::

PokedexTileGraphics: INCBIN "gfx/pokedex/pokedex.2bpp"
PokedexTileGraphicsEnd:

WorldMapTileGraphics: INCBIN "gfx/town_map/town_map.2bpp"
WorldMapTileGraphicsEnd:

PlayerCharacterTitleGraphics: INCBIN "gfx/title/player.2bpp"
PlayerCharacterTitleGraphicsEnd:
