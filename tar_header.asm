; EasyTAR 0.1 alpha - USTAR header core, SjASMPlus
; Standalone module, not a complete application.
; Input: tar_name (NUL terminated, max 99 bytes), tar_size (LE32).
; Output: tar_header (512 bytes), carry on invalid name.
tar_build:
    ld hl,tar_header
    ld de,tar_header+1
    ld bc,511
    ld (hl),0
    ldir
    ld hl,tar_name
    ld de,tar_header
    ld b,100
    ld a,(hl)
    or a
    jr z,.bad
.copy:
    ld a,(hl)
    or a
    jr z,.fields
    ld (de),a
    inc hl
    inc de
    djnz .copy
.bad:
    scf
    ret
.fields:
    ld hl,tar_defaults
    ld de,tar_header+100
    ld bc,24
    ldir
    ld hl,tar_size
    ld de,tar_work
    ld bc,4
    ldir
    ld hl,tar_header+134
    ld b,11
    call tar_octal
    ld hl,tar_time
    ld de,tar_header+136
    ld bc,12
    ldir
    ld a,'0'
    ld (tar_header+156),a
    ld hl,tar_magic
    ld de,tar_header+257
    ld bc,8
    ldir
    call tar_sum
    ld (tar_work),hl
    ld (tar_work+2),de
    ld hl,tar_header+153
    ld b,6
    call tar_octal
    xor a
    ld (tar_header+154),a
    ld a,32
    ld (tar_header+155),a
    or a
    ret
; HL = last digit address, B = digit count; destroys tar_work.
tar_octal:
.loop:
    ld a,(tar_work)
    and 7
    add a,'0'
    ld (hl),a
    dec hl
    ld c,3
.shift:
    push hl
    ld hl,tar_work+3
    srl (hl)
    dec hl
    rr (hl)
    dec hl
    rr (hl)
    dec hl
    rr (hl)
    pop hl
    dec c
    jr nz,.shift
    djnz .loop
    ret
 ; Unsigned checksum, DE:HL = 32-bit result.
tar_sum:
    ld hl,0
    ld de,0
    ld ix,tar_header
    ld bc,512
.loop:
    ld a,b
    cp 1
    jr nz,.normal
    ld a,c
    cp 101
    jr c,.normal
    cp 109
    jr nc,.normal
    ld a,32
    jr .add
.normal:
    ld a,(ix+0)
.add:
    add a,l
    ld l,a
    jr nc,.next
    inc h
    jr nz,.next
    inc de
.next:
    inc ix
    dec bc
    ld a,b
    or c
    jr nz,.loop
    ret
tar_defaults:
    db '0000644',0,'0000000',0,'0000000',0
tar_time:
    db '00000000000',0
tar_magic:
    db 'ustar',0,'00'
tar_name: ds 100,0
tar_size: ds 4,0
tar_work: ds 4,0
tar_header: ds 512,0
