; EasyTAR 0.2 - BSDOS sector adapter, based on SARAH disk_operations_bsdos.asm
; Separate input/output file IDs and sector positions. Carry = error.
; Caller must obtain/create file IDs and validate lengths before transfer.
; Sector positions are 16-bit; no wrap permitted.
bs_call:
    push iy
    call #3C9E
    rst #20
    call #3C98
    pop iy
    ret
bs_read_sector:
    ld hl,(bs_in_id)
    ld bc,(bs_in_sector)
    ld ix,bs_in_buffer
    ld e,1
    ld a,#22
    call tree_read_call
    ccf
    ret c
    ld hl,(bs_in_sector)
    inc hl
    ld (bs_in_sector),hl
    ld a,(tree_mode)
    or a
    call nz,progress_sector
    or a
    ret
bs_write_sector:
    ld hl,(bs_out_id)
    ld bc,(bs_out_sector)
    ld ix,bs_out_buffer
    ld e,1
    ld a,#25
    call bs_call
    ccf
    ret c
    ld hl,(bs_out_sector)
    inc hl
    ld (bs_out_sector),hl
    ld a,(tree_mode)
    or a
    call z,progress_sector
    or a
    ret
; Reset both stream cursors. IDs supplied separately.
bs_reset:
    call bs_reset_input
    jp bs_reset_output
bs_reset_input:
    ld hl,0
    ld (bs_in_sector),hl
    ld hl,1024
    ld (bs_in_used),hl
    ret
bs_reset_output:
    ld hl,0
    ld (bs_out_sector),hl
    ld (bs_out_used),hl
    ret
; Read one byte into A. Carry = disk error. Preserves BC, DE, HL, IX.
; Caller must enforce logical EOF (last physical sector may contain padding).
bs_getbyte:
    push hl
    ld hl,bs_in_left
    call bs_take_byte
    pop hl
    ret c
    jp bs_getbyte_raw
bs_getbyte_raw:
    push bc
    push de
    push hl
    push ix
    ld hl,(bs_in_used)
    ld a,h
    cp 4
    jr c,.ready
    call bs_read_sector
    jr c,.exit
    ld hl,0
.ready:
    push hl
    ld de,bs_in_buffer
    add hl,de
    ld a,(hl)
    pop hl
    inc hl
    ld (bs_in_used),hl
    or a
.exit:
    pop ix
    pop hl
    pop de
    pop bc
    ret
; Write A to stream. Preserves BC, DE, HL, IX. Carry = error.
bs_putbyte:
    push af
    push hl
    ld hl,bs_out_left
    call bs_take_byte
    pop hl
    jr c,.full
    pop af
    jp bs_putbyte_raw
.full:
    pop af
    scf
    ret
bs_putbyte_raw:
    push bc
    push de
    push hl
    push ix
    ld hl,(bs_out_used)
    ld de,bs_out_buffer
    add hl,de
    ld (hl),a
    ld hl,(bs_out_used)
    inc hl
    ld (bs_out_used),hl
    ld a,h
    cp 4
    jr c,.ok
    call bs_write_sector
    jr c,.exit
    ld hl,0
    ld (bs_out_used),hl
.ok:
    or a
.exit:
    pop ix
    pop hl
    pop de
    pop bc
    ret
; Flush partial sector with physical zero padding. Does not change logical size.
bs_flush:
    ld hl,(bs_out_used)
    ld a,h
    or l
    ret z
.loop:
    xor a
    call bs_putbyte_raw
    ret c
    ld hl,(bs_out_used)
    ld a,h
    or l
    jr nz,.loop
    ret
bs_in_id: dw 0
bs_out_id: dw 0
bs_in_sector: dw 0
bs_out_sector: dw 0
bs_in_used: dw 1024
bs_out_used: dw 0
bs_in_buffer: ds 1024,0
bs_out_buffer: ds 1024,0

; Decrement LE32 remaining count, reject zero. Preserves BC, DE.
bs_take_byte:
    push hl
    ld a,(hl)
    inc hl
    or (hl)
    inc hl
    or (hl)
    inc hl
    or (hl)
    pop hl
    jr z,.empty
    ld a,(hl)
    sub 1
    ld (hl),a
    inc hl
    ld a,(hl)
    sbc a,0
    ld (hl),a
    inc hl
    ld a,(hl)
    sbc a,0
    ld (hl),a
    inc hl
    ld a,(hl)
    sbc a,0
    ld (hl),a
    or a
    ret
.empty:
    scf
    ret
bs_in_left: ds 4,0
bs_out_left: ds 4,0
