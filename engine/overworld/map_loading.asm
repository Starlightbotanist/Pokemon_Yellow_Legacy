; function to play a sound when changing maps
_PlayMapChangeSound::
	ld a, [wCurMapTileset]
	cp FACILITY
	jr z, .didNotGoThroughDoor
	cp CEMETERY
	jr z, .didNotGoThroughDoor
	lda_coord 8, 8 ; upper left tile of the 4x4 square the player's sprite is standing on
	cp $0b ; door tile in tileset 0
	jr nz, .didNotGoThroughDoor
	ld a, SFX_GO_INSIDE
	jr .playSound
.didNotGoThroughDoor
	ld a, SFX_GO_OUTSIDE
.playSound
	call PlaySound
	ld a, [wMapPalOffset]
	and a
	jr nz, BlackoutForLCDOnMapLoad
	call GBFadeOutToBlack
	jr StartLCDOnMapLoad

BlackoutForLCDOnMapLoad::
	; Hide graphics while returning from a battle or changing dark maps.
	ld a, $ff
	call SetAllGBPalettes
StartLCDOnMapLoad:
	ld a, TRUE
	ldh [hMapLoadWithLCDOn], a
	ret

PrepareLCDOnMapLoad::
	; Present any pending camera frame before changing the map's scroll.
	ldh a, [hOverworldFrameState]
	and a
	call nz, DelayFrame
	xor a
	ldh [hAutoBGTransferEnabled], a
	ld [wUpdateSpritesEnabled], a
	jp HideSprites

_CopyMapViewToVRAM::
; Copy the current map view to the background tile map at de.
	ld hl, wTileMap
	ld a, SCREEN_HEIGHT
.rowLoop
	push af
	ld bc, SCREEN_WIDTH
	ldh a, [hMapLoadWithLCDOn]
	and a
	jr z, .lcdOff
	call CopyMapDataToVRAM
	jr .nextRow
.lcdOff
	call CopyData
.nextRow
	ld a, BG_MAP_WIDTH - SCREEN_WIDTH
	add e
	ld e, a
	jr nc, .noCarry
	inc d
.noCarry
	pop af
	dec a
	jr nz, .rowLoop
	ret
