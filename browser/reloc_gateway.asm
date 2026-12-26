; sjasmplus, raw binary. Init via direct CALL base, DI, stack in ZX RAM.
; Caller is SRAM 0; browser page at base+15. No port readback.
    DEVICE ZXSPECTRUM48
    ORG 0
    jr init
    nop
    jp dos_call
    jp browser_call
    jp install
    jp buffer_addr
    db 110 ; +15 browser page
    db 0   ; +16 reserved
    db 0   ; +17 reserved
    db 0   ; +18 relocated flag
init:
    pop hl
    push hl
    dec hl
    ld d,(hl)
    dec hl
    ld e,(hl)
    push de
    pop ix
    bit 0,(ix+18)
    ret nz
    ; patch absolute operands using table of offsets, indexed by base
    ld hl,fixups
    add hl,de
.loop:
    ld c,(hl)
    inc hl
    ld b,(hl)
    inc hl
    ld a,b
    or c
    jr z,.done
    push hl
    ld h,b
    ld l,c
    add hl,de
    ld c,(hl)
    inc hl
    ld b,(hl)
    push hl
    ld h,b
    ld l,c
    add hl,de
    ld b,h
    ld c,l
    pop hl
    ld (hl),b
    dec hl
    ld (hl),c
    pop hl
    jr .loop
.done:
    set 0,(ix+18)
    ret
; A=BSDOS service; all service arguments/results passed unchanged.
dos_call:
    push af
    ld a,#40 ; BSROM, write disabled
    out (#17),a
    pop af
    call #3c9e
    rst #20
    di
    call #3c98
    push af
p2: ld a,(br_page)
    out (#17),a
    pop af
    ret
; Call fixed GUI entry #0018; return to configured caller page.
browser_call:
    push af
p3: ld a,(br_page)
    out (#17),a
    pop af
    call #0018
    di
    push af
    ld a,#40 ; BSROM, write disabled
    out (#17),a
    pop af
    ret
; HL=resident image, BC=nonzero length <= 16384, both in stable RAM.
install:
    push af
p5: ld a,(br_page)
    out (#17),a
    ld de,0
    ldir
    ld a,#40 ; BSROM, write disabled
    out (#17),a
    pop af
    ret
buffer_addr:
p7: ld hl,buffer
    ret
br_page equ 15
fixups:
    dw 4,7,10,13,p2+1,p3+1,p5+1,p7+1,0
buffer: ds 32,0
    SAVEBIN "reloc_gateway.bin",0,$
