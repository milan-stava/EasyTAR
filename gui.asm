; Minimal standalone ROM-based UI, manual native BSDOS names.
; Requires 48K ROM keyboard interrupt and normal BASIC environment.
ui_start:
    ld a,2
    call #1601
.menu:
    call #0daf
    ld hl,ui_menu
    call ui_print
    call ui_key
    cp 'Q'
    ret z
    cp 'P'
    jp z,.pack
    cp 'D'
    jr z,.unpack
    cp 'U'
    jp nz,.menu
.unpack:
    ld a,1
    call browser_dialog
    jp c,.menu
    ld (unpack_id),hl
    ld a,#12
    call bs_call
    jp nc,.menu
    ld (unpack_source),de
    ld bc,(unpack_id)
    call bs_open_id
    jp c,.result
    ld a,2
    call browser_dialog
    jp c,.menu
    ld a,#12
    call bs_call
    jp nc,.menu
    ld a,(unpack_source)
    cp e
    jr nz,.bad_disk
    call #0daf
    call job_unpack
    jp .result
.bad_disk:
    call #0daf
    ld hl,ui_same_disk
    call ui_print
    scf
    jp .result
.pack:
    call browser_select
    jp c,.result
    call #0daf
    ld hl,ui_archive
    call ui_print
    ld de,bs_output_name
    call ui_name
    jp c,.menu
    call job_pack
.result:
    ld hl,ui_ok
    jr nc,.show
    ld hl,ui_error
.show:
    call ui_print
    call ui_key
    jp .menu
; DE destination, 10 space-padded characters; empty ENTER cancels.
ui_name:
    push de
    pop ix
    ld b,0
.loop:
    push bc
    push ix
    call ui_key
    pop ix
    pop bc
    cp 13
    jr z,.end
    cp 12
    jr nz,.char
    ld a,b
    or a
    jr z,.loop
    dec b
    dec ix
    ld a,8
    call ui_echo
    ld a,32
    call ui_echo
    ld a,8
    call ui_echo
    jr .loop
.char:
    ld c,a
    ld a,b
    cp 10
    jr nc,.loop
    ld a,c
    cp 'A'
    jr c,.other
    cp 'Z'+1
    jr c,.store
.other:
    cp '0'
    jr c,.punct
    cp '9'+1
    jr c,.store
.punct:
    cp '.'
    jr z,.store
    cp '-'
    jr z,.store
    cp '_'
    jr nz,.loop
.store:
    ld (ix+0),a
    inc ix
    inc b
    call ui_echo
    jr .loop
.end:
    ld a,13
    call ui_echo
    ld a,b
    or a
    jr z,.cancel
    ld a,10
    sub b
    ret z
    ld b,a
.pad:
    ld (ix+0),32
    inc ix
    djnz .pad
    or a
    ret
.cancel:
    scf
    ret
ui_echo:
    push bc
    push de
    push hl
    push ix
    rst #10
    pop ix
    pop hl
    pop de
    pop bc
    ret
ui_print:
    ld a,(hl)
    or a
    ret z
    inc hl
    call ui_echo
    jr ui_print
ui_key:
    xor a
    ld (23560),a
.wait:
    halt
    ld a,(23560)
    or a
    jr z,.wait
    cp 'a'
    ret c
    cp 'z'+1
    ret nc
    sub 32
    ret
ui_menu: db 'EasyTAR 1.0 A2',13,13,'P - Pack',13,'D - Depack',13,'Q - Quit',13,0
ui_archive: db 13,'Archive name: ',0
ui_ok: db 13,'Done. Press a key.',0
ui_error: db 13,'Error. Press a key.',0

ui_same_disk: db "Select target on source disk.",13,0
unpack_id: dw 0
unpack_source: dw 0
