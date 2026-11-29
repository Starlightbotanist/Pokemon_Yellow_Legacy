AdvanceOverworldPlayer::
	ld a, OVERWORLD_FRAME_BUILDING
	ldh [hOverworldFrameState], a
	ld hl, wFlags_0xcd60
	res 2, [hl]
	ld a, [wWalkCounter]
	push af
	ld a, [wUpdateSpritesEnabled]
	push af
	ld a, $ff
	ld [wUpdateSpritesEnabled], a

	ld a, [wWalkBikeSurfState]
	dec a ; riding a bike?
	jr nz, .checkRunningOrSurfing
	ld a, [wd736]
	bit 6, a ; jumping a ledge?
	jr nz, .checkRunningOrSurfing
	call DoBikeSpeedup
	call DoBikeSpeedup
	call DoBikeSpeedup
	jr .normalAdvance
.checkRunningOrSurfing
	ld a, [wNoSprintSteps]
	and a
	jr nz, .normalAdvance
	ld a, [wWalkBikeSurfState]
	cp 2 ; surfing?
	jr z, .speedUp
	ldh a, [hJoyHeld]
	and B_BUTTON
	jr z, .normalAdvance
.speedUp
	call DoBikeSpeedup
.normalAdvance
	ld hl, wNoSprintSteps
	ld a, [hl]
	and a
	jr z, .move
	dec [hl]
.move
	call AdvancePlayerSprite
	pop af
	ld [wUpdateSpritesEnabled], a
	ld a, [wWalkCounter]
	ld c, a
	pop af
	sub c
	ld c, a

	; Split each two-pixel advance across both display frames, as in
	; Shin Poké Red / PureRGB. Keep Yellow's logic and follower on their
	; original tick, including when running, cycling, and surfing.
	ld a, [wOptions]
	bit BIT_OVERWORLD_60FPS, a
	ld a, c
	jr nz, .smoothScroll
	add a
	jp ScrollBackgroundAndSprites
.smoothScroll
	push af
	call ScrollBackgroundAndSprites
	ld a, OVERWORLD_FRAME_BUILDING_MIDPOINT
	ldh [hOverworldFrameState], a
	call DelayFrame
	ld a, 1
	ldh [hOverworldExtraFrame], a
	ld a, OVERWORLD_FRAME_BUILDING
	ldh [hOverworldFrameState], a
	pop af
	jp ScrollBackgroundAndSprites

; Preserve scripted movement and Cycling Road's restrictions at higher speeds.
DoBikeSpeedup:
	; Leave the last unit of a tile to the normal advance.
	ld a, [wWalkCounter]
	cp 1
	ret z
	ld a, [wNPCMovementScriptPointerTableNum]
	and a
	ret nz
	ld a, [wCurMap]
	cp ROUTE_17
	jr nz, AdvancePlayerSprite
	ldh a, [hJoyHeld]
	and D_UP | D_LEFT | D_RIGHT
	ret nz
	; fallthrough

AdvancePlayerSprite:
	ld a, [wSpritePlayerStateData1YStepVector]
	ld b, a
	ld a, [wSpritePlayerStateData1XStepVector]
	ld c, a
	ld hl, wWalkCounter ; walking animation counter
	dec [hl]
	jr nz, .afterUpdateMapCoords
; if it's the end of the animation, update the player's map coordinates
	ld hl, wPikachuOverworldStateFlags
	res 5, [hl]
	ld a, [wYCoord]
	add b
	ld [wYCoord], a
	ld a, [wXCoord]
	add c
	ld [wXCoord], a
.afterUpdateMapCoords
	ld a, [wWalkCounter] ; walking animation counter
	cp $07
	ret nz
; if this is the first iteration of the animation
	ld a, c
	cp $01
	jr nz, .checkIfMovingWest
; moving east
	ld a, [wMapViewVRAMPointer]
	ld e, a
	and $e0
	ld d, a
	ld a, e
	add $02
	and $1f
	or d
	ld [wMapViewVRAMPointer], a
	jr .adjustXCoordWithinBlock
.checkIfMovingWest
	cp $ff
	jr nz, .checkIfMovingSouth
; moving west
	ld a, [wMapViewVRAMPointer]
	ld e, a
	and $e0
	ld d, a
	ld a, e
	sub $02
	and $1f
	or d
	ld [wMapViewVRAMPointer], a
	jr .adjustXCoordWithinBlock
.checkIfMovingSouth
	ld a, b
	cp $01
	jr nz, .checkIfMovingNorth
; moving south
	ld a, [wMapViewVRAMPointer]
	add $40
	ld [wMapViewVRAMPointer], a
	jr nc, .adjustXCoordWithinBlock
	ld a, [wMapViewVRAMPointer + 1]
	inc a
	and $03
	or $98
	ld [wMapViewVRAMPointer + 1], a
	jr .adjustXCoordWithinBlock
.checkIfMovingNorth
	cp $ff
	jr nz, .adjustXCoordWithinBlock
; moving north
	ld a, [wMapViewVRAMPointer]
	sub $40
	ld [wMapViewVRAMPointer], a
	jr nc, .adjustXCoordWithinBlock
	ld a, [wMapViewVRAMPointer + 1]
	dec a
	and $03
	or $98
	ld [wMapViewVRAMPointer + 1], a
.adjustXCoordWithinBlock
	ld a, c
	and a
	jr z, .pointlessJump ; mistake?
.pointlessJump
	ld hl, wXBlockCoord
	ld a, [hl]
	add c
	ld [hl], a
	cp $02
	jr nz, .checkForMoveToWestBlock
; moved into the tile block to the east
	xor a
	ld [hl], a
	ld hl, wXOffsetSinceLastSpecialWarp
	inc [hl]
	ld de, wCurrentTileBlockMapViewPointer
	call MoveTileBlockMapPointerEast
	jr .updateMapView
.checkForMoveToWestBlock
	cp $ff
	jr nz, .adjustYCoordWithinBlock
; moved into the tile block to the west
	ld a, $01
	ld [hl], a
	ld hl, wXOffsetSinceLastSpecialWarp
	dec [hl]
	ld de, wCurrentTileBlockMapViewPointer
	call MoveTileBlockMapPointerWest
	jr .updateMapView
.adjustYCoordWithinBlock
	ld hl, wYBlockCoord
	ld a, [hl]
	add b
	ld [hl], a
	cp $02
	jr nz, .checkForMoveToNorthBlock
; moved into the tile block to the south
	xor a
	ld [hl], a
	ld hl, wYOffsetSinceLastSpecialWarp
	inc [hl]
	ld de, wCurrentTileBlockMapViewPointer
	ld a, [wCurMapWidth]
	call MoveTileBlockMapPointerSouth
	jr .updateMapView
.checkForMoveToNorthBlock
	cp $ff
	jr nz, .updateMapView
; moved into the tile block to the north
	ld a, $01
	ld [hl], a
	ld hl, wYOffsetSinceLastSpecialWarp
	dec [hl]
	ld de, wCurrentTileBlockMapViewPointer
	ld a, [wCurMapWidth]
	call MoveTileBlockMapPointerNorth
.updateMapView
	call LoadCurrentMapView
	ld a, [wSpritePlayerStateData1YStepVector]
	cp $01
	jr nz, .checkIfMovingNorth2
; if moving south
	jp ScheduleSouthRowRedraw
.checkIfMovingNorth2
	cp $ff
	jr nz, .checkIfMovingEast2
; if moving north
	jp ScheduleNorthRowRedraw
.checkIfMovingEast2
	ld a, [wSpritePlayerStateData1XStepVector]
	cp $01
	jr nz, .checkIfMovingWest2
; if moving east
	jp ScheduleEastColumnRedraw
.checkIfMovingWest2
	cp $ff
	ret nz
; if moving west
	jp ScheduleWestColumnRedraw

ScrollBackgroundAndSprites:
; a = pixels to scroll, step vectors are -1, 0, or 1.
	ld d, a
	ld a, [wSpritePlayerStateData1YStepVector]
	call .scale
	ld b, a
	ld a, [wSpritePlayerStateData1XStepVector]
	call .scale
	ld c, a
; shift all the sprites in the direction opposite of the player's motion
; so that the player appears to move relative to them
	ld hl, wSprite01StateData1YPixels
	ld e, 15
.spriteShiftLoop
	ld a, [hl]
	sub b
	ld [hli], a
	inc l
	ld a, [hl]
	sub c
	ld [hl], a
	ld a, $0e
	add l
	ld l, a
	dec e
	jr nz, .spriteShiftLoop
.done
	ldh a, [hSCY]
	add b
	ldh [hSCY], a ; update background scroll Y
	ldh a, [hSCX]
	add c
	ldh [hSCX], a ; update background scroll X
	ret

.scale
	and a
	ret z
	bit 7, a
	ld a, d
	ret z
	cpl
	inc a
	ret

; the following four functions are used to move the pointer to the upper left
; corner of the tile block map in the direction of motion

MoveTileBlockMapPointerEast::
	ld a, [de]
	add $01
	ld [de], a
	ret nc
	inc de
	ld a, [de]
	inc a
	ld [de], a
	ret

MoveTileBlockMapPointerWest::
	ld a, [de]
	sub $01
	ld [de], a
	ret nc
	inc de
	ld a, [de]
	dec a
	ld [de], a
	ret

MoveTileBlockMapPointerSouth::
	add MAP_BORDER * 2
	ld b, a
	ld a, [de]
	add b
	ld [de], a
	ret nc
	inc de
	ld a, [de]
	inc a
	ld [de], a
	ret

MoveTileBlockMapPointerNorth::
	add MAP_BORDER * 2
	ld b, a
	ld a, [de]
	sub b
	ld [de], a
	ret nc
	inc de
	ld a, [de]
	dec a
	ld [de], a
	ret
