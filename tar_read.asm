; Parse bounded ASCII octal field. HL=field, B=width.
; Output tar_work LE32, carry on malformed/overflow.
tar_parse_octal:
    xor a
    ld (tar_work),a
    ld (tar_work+1),a
    ld (tar_work+2),a
    ld (tar_work+3),a
    ld d,0 ; digit seen
    ld e,0 ; terminator seen
.loop:
    ld a,(hl)
    inc hl
    cp 32
    jr z,.space
    or a
    jr z,.endchar
    cp '0'
    jr c,.bad
    cp '8'
    jr nc,.bad
    ld c,a
    ld a,e
    or a
    jr nz,.bad
    ld d,1
    push bc
    push hl
    ld b,3
.shift:
    ld hl,tar_work
    sla (hl)
    inc hl
    rl (hl)
    inc hl
    rl (hl)
    inc hl
    rl (hl)
    jr c,.overflow
    djnz .shift
    ld a,c
    sub '0'
    ld hl,tar_work
    or (hl)
    ld (hl),a
    pop hl
    pop bc
    jr .next
.overflow:
    pop hl
    pop bc
.bad:
    scf
    ret
.space:
    ld a,d
    or a
    jr z,.next
.endchar:
    ld e,1
.next:
    djnz .loop
    ld a,d
    or a
    jr z,.bad
    ret

; Validate checksum and size. A=0 regular, A=1 zero block,
; A=2 unsupported member. Carry=invalid header.
tar_read_header:
    ld hl,tar_header
    ld bc,512
.zero:
    ld a,(hl)
    or a
    jr nz,.nonzero
    inc hl
    dec bc
    ld a,b
    or c
    jr nz,.zero
    ld a,1
    or a
    ret
.nonzero:
    ld hl,tar_header+148
    ld b,8
    call tar_parse_octal
    ret c
    call tar_sum
    ld bc,(tar_work)
    or a
    sbc hl,bc
    jr nz,.bad
    ex de,hl
    ld bc,(tar_work+2)
    or a
    sbc hl,bc
    jr nz,.bad
    ld hl,tar_header+124
    ld b,12
    call tar_parse_octal
    ret c
    ld hl,(tar_work)
    ld (tar_size),hl
    ld hl,(tar_work+2)
    ld (tar_size+2),hl
    ld a,(tar_header+156)
    or a
    ret z
    cp '5'
    jr nz,.regular
    ld a,3
    or a
    ret
.regular:
    cp '0'
    jr nz,.unsupported
    xor a
    ret
.unsupported:
    ld a,2
    or a
    ret
.bad:
    scf
    ret

; Padding byte count for current tar_size, HL=0..511.
tar_padding:
    ld hl,0
    ld de,(tar_size)
    or a
    sbc hl,de
    ld a,h
    and 1
    ld h,a
    ret
