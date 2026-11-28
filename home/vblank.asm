VBlank::

	push af
	push bc
	push de
	push hl

	ldh a, [rVBK] ; vram bank
	push af
	xor a
	ldh [rVBK], a ; reset vram bank to 0

	ldh a, [hLoadedROMBank]
	ld [wVBlankSavedROMBank], a
	; Scheduled VRAM copies still read from the caller's bank.
	ldh a, [hDelayFrameBank]
	and a
	call nz, BankswitchCommon

	ldh a, [hOverworldFrameState]
	add a ; carry is set while a camera frame is being built
	jr c, .keepScroll
	ldh a, [hSCX]
	ldh [rSCX], a
	ldh a, [hSCY]
	ldh [rSCY], a
.keepScroll

	ld a, [wDisableVBlankWYUpdate]
	and a
	jr nz, .ok
	ldh a, [hWY]
	ldh [rWY], a
.ok

	call AutoBgMapTransfer
	call VBlankCopyBgMap
	ldh a, [hOverworldFrameState]
	add a
	call nc, RedrawRowOrColumn
	call VBlankCopy
	call VBlankCopyDouble
	ldh a, [hMapLoadWithLCDOn]
	and a
	call z, UpdateMovingBgTiles
	ldh a, [hOverworldFrameState]
	add a
	jr c, .skipOAM
	call hDMARoutine
	ldh a, [hOverworldFrameState]
	and a
	jr z, .prepareOAM
	xor a
	ldh [hOverworldFrameState], a
	jr .skipOAM
.prepareOAM
	ld a, BANK(PrepareOAMData)
	call BankswitchCommon
	call PrepareOAMData
.skipOAM

	; VBlank-sensitive operations end.
	call TrackPlayTime ; keep track of time played

	call Random
	call ReadJoypad

	ldh a, [hOverworldFrameState]
	add a
	jr c, .skipZeroing
	xor a
	ldh [hVBlankOccurred], a

.skipZeroing
	ldh a, [hFrameCounter]
	and a
	jr z, .skipDec
	dec a
	ldh [hFrameCounter], a

.skipDec
	call FadeOutAudio

	ld a, BANK(Music_DoLowHealthAlarm)
	call BankswitchCommon
	call Music_DoLowHealthAlarm
	ld a, BANK(Audio1_UpdateMusic)
	call BankswitchCommon
	call Audio1_UpdateMusic

	call SerialFunction

	ld a, [wVBlankSavedROMBank]
	ldh [hLoadedROMBank], a
	ld [MBC1RomBank], a

	pop af
	ldh [rVBK], a

	pop hl
	pop de
	pop bc
	pop af
	reti


DelayFrame::
; Wait for the next vblank interrupt.
; As a bonus, this saves battery.

DEF NOT_VBLANKED EQU 1

	ld a, NOT_VBLANKED
	ldh [hVBlankOccurred], a
	ldh a, [hOverworldFrameState]
	add a
	call c, PrepareOverworldOAM
.halt
	ldh a, [hVBlankOccurred]
	and a
	ret z
	halt
	nop
	jr .halt

; Adapted from Shin Poké Red / PureRGB. Build the OAM buffer before DMA.
PrepareOverworldOAM:
	push bc
	push de
	push hl
	ldh a, [hLoadedROMBank]
	ldh [hDelayFrameBank], a
	farcall PrepareOAMData
	xor a
	ldh [hDelayFrameBank], a
	ld a, OVERWORLD_FRAME_READY
	ldh [hOverworldFrameState], a
	pop hl
	pop de
	pop bc
	ret
