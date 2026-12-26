; Block transfer between existing 1024-byte sector buffers.
; All logical counters are checked before copying. Carry = error.
tar_copy_member:
    ld hl,(tar_size)
    ld (copy_left),hl
    ld hl,(tar_size+2)
    ld (copy_left+2),hl
.loop:
    ld hl,(copy_left)
    ld de,(copy_left+2)
    ld a,h
    or l
    or d
    or e
    ret z
    ld a,(progress_active)
    or a
    jr z,.slow
    ld a,(tree_mode)
    or a
    jr z,.pack_fast
    call unpack_fast
    jr .fast_result
.pack_fast:
    call fast_try
.fast_result:
    ret c
    jp nz,.loop
.slow:
    ld hl,(bs_in_used)
    ld a,h
    cp 4
    jr c,.ready
    call bs_read_sector
    ret c
    ld hl,0
    ld (bs_in_used),hl
.ready:
    ; BC = min(input available, output available, member remaining)
    ld de,(bs_in_used)
    ld hl,1024
    or a
    sbc hl,de
    ld b,h
    ld c,l
    ld de,(bs_out_used)
    ld hl,1024
    or a
    sbc hl,de
    or a
    sbc hl,bc
    jr nc,.out_ok
    add hl,bc
    ld b,h
    ld c,l
.out_ok:
    ld hl,(copy_left+2)
    ld a,h
    or l
    jr nz,.count_ok
    ld hl,(copy_left)
    or a
    sbc hl,bc
    jr nc,.count_ok
    add hl,bc
    ld b,h
    ld c,l
.count_ok:
    ld a,b
    or c
    jp z,bs_file_error
    ld (copy_chunk),bc
    ld hl,bs_in_left
    call copy_sub32
    ret c
    ld hl,bs_out_left
    call copy_sub32
    ret c
    ld hl,copy_left
    call copy_sub32
    ret c
    ld hl,(bs_out_used)
    ld de,bs_out_buffer
    add hl,de
    ex de,hl
    ld hl,(bs_in_used)
    ld bc,bs_in_buffer
    add hl,bc
    ld bc,(copy_chunk)
    ldir
    ld bc,(copy_chunk)
    ld hl,(bs_in_used)
    add hl,bc
    ld (bs_in_used),hl
    ld hl,(bs_out_used)
    add hl,bc
    ld (bs_out_used),hl
    ld a,h
    cp 4
    jp c,.loop
    call bs_write_sector
    ret c
    ld hl,0
    ld (bs_out_used),hl
    jp .loop
; Subtract chunk from LE32 counter at HL; carry on underflow.
copy_sub32:
    ld bc,(copy_chunk)
    ld a,(hl)
    sub c
    ld (hl),a
    inc hl
    ld a,(hl)
    sbc a,b
    ld (hl),a
    inc hl
    ld a,(hl)
    sbc a,0
    ld (hl),a
    inc hl
    ld a,(hl)
    sbc a,0
    ld (hl),a
    ret
copy_chunk: dw 0
; Write current member header, body and TAR padding.
; Caller resets only input stream when moving to next member.
tar_pack_member:
    call tar_build
    ret c
    ld hl,tar_header
    ld bc,512
.header:
    ld a,(hl)
    call bs_putbyte
    ret c
    inc hl
    dec bc
    ld a,b
    or c
    jr nz,.header
    call tar_copy_member
    ret c
    call tar_padding
    ld b,h
    ld c,l
    jp tar_write_zeros
; Append end marker and flush archive physical sector.
tar_finish_archive:
    ld bc,1024
    call tar_write_zeros
    ret c
    jp bs_flush
tar_write_zeros:
    ld a,b
    or c
    ret z
.loop:
    xor a
    call bs_putbyte
    ret c
    dec bc
    ld a,b
    or c
    jr nz,.loop
    ret
; Read next 512-byte header; caller checks archive remaining length first.
tar_next_header:
    ld hl,tar_header
    ld bc,512
.loop:
    call bs_getbyte
    ret c
    ld (hl),a
    inc hl
    dec bc
    ld a,b
    or c
    jr nz,.loop
    jp tar_read_header
; Extract current regular member; caller validates name, type, size and bounds.
; Output stream must be reset independently before calling.
tar_unpack_member:
    call tar_copy_member
    ret c
    call bs_flush
    ret c
    call tar_padding
    ld b,h
    ld c,l
    ld a,b
    or c
    ret z
.skip:
    call bs_getbyte
    ret c
    dec bc
    ld a,b
    or c
    jr nz,.skip
    ret
copy_left: ds 4,0

; Pack only: full 16-sector chunks, pending output either 0 or 512.
; Return NZ if transferred, Z if slow path required, CY on failure.
fast_try:
    ld hl,(bs_in_used)
    ld de,1024
    or a
    sbc hl,de
    jp nz,.skip
    ld hl,(copy_left+2)
    ld a,h
    or l
    jr nz,.size_ok
    ld hl,(copy_left)
    ld de,16384
    or a
    sbc hl,de
    jp c,.skip
.size_ok:
    ld hl,(bs_out_used)
    ld a,l
    or a
    jp nz,.skip
    ld a,h
    or a
    jr z,.aligned
    cp 2
    jp nz,.skip
    ld hl,bs_out_buffer
    ld de,fast_buffer
    ld bc,512
    ldir
.aligned:
    ld hl,(bs_out_used)
    ld de,fast_buffer
    add hl,de
    push hl
    pop ix
    ld hl,(bs_in_id)
    ld bc,(bs_in_sector)
    ld e,16
    ld a,#22
    call bs_call
    ccf
    ret c
    ld hl,(bs_in_sector)
    ld de,16
    add hl,de
    ld (bs_in_sector),hl
    ld ix,fast_buffer
    ld hl,(bs_out_id)
    ld bc,(bs_out_sector)
    ld e,16
    ld a,#25
    call bs_call
    ccf
    ret c
    ld hl,(bs_out_sector)
    ld de,16
    add hl,de
    ld (bs_out_sector),hl
    ld hl,(bs_out_used)
    ld a,h
    or l
    jr z,.account
    ld hl,fast_buffer+16384
    ld de,bs_out_buffer
    ld bc,512
    ldir
.account:
    ld bc,16384
    ld (copy_chunk),bc
    ld hl,bs_in_left
    call copy_sub32
    ret c
    ld hl,bs_out_left
    call copy_sub32
    ret c
    ld hl,copy_left
    call copy_sub32
    ret c
    ld b,16
.progress:
    call progress_sector
    djnz .progress
    ld a,1
    or a
    ret
.skip:
    xor a
    ret
