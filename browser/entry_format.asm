; RAM-side formatter, independent of paging and display driver.
; Input: br_header from successful GETSUB. Output: br_entry_text.
; Layout: 10 name chars, space, 3 decimal type digits, space,
; 10 decimal size digits, zero terminator. Raw type is intentional.
; AF BC DE HL IX volatile. Does not classify deleted entries.
br_format_entry:
    ld hl,br_header+6
    ld de,br_entry_text
    ld b,10
.name:
    ld a,(hl)
    cp 32
    jr c,.space
    cp 127
    jr c,.store
.space:
    ld a,32
.store:
    ld (de),a
    inc hl
    inc de
    djnz .name
    ld a,32
    ld (de),a
    inc de
    ld a,(br_header+5)
    ld b,'0'
.hundreds:
    cp 100
    jr c,.hundreds_done
    sub 100
    inc b
    jr .hundreds
.hundreds_done:
    push af
    ld a,b
    ld (de),a
    inc de
    pop af
    ld b,'0'
.tens:
    cp 10
    jr c,.tens_done
    sub 10
    inc b
    jr .tens
.tens_done:
    push af
    ld a,b
    ld (de),a
    inc de
    pop af
    add a,'0'
    ld (de),a
    inc de
    ld a,32
    ld (de),a
    ld hl,br_header+24
    ld de,br_decimal_work
    ld bc,4
    ldir
    ld hl,br_entry_text+24
    ld b,10
.digit:
    push bc
    push hl
    call br_div10
    pop hl
    add a,'0'
    ld (hl),a
    dec hl
    pop bc
    djnz .digit
    ld hl,br_entry_text+15
    ld b,9
.trim:
    ld a,(hl)
    cp '0'
    ret nz
    ld (hl),32
    inc hl
    djnz .trim
    ret
; Unsigned little-endian 32-bit division by ten in place.
; A = remainder. BC HL volatile.
br_div10:
    ld hl,br_decimal_work+3
    ld b,4
    xor a
.byte:
    ld c,8
.bit:
    sla (hl)
    rla
    cp 10
    jr c,.next
    sub 10
    inc (hl)
.next:
    dec c
    jr nz,.bit
    dec hl
    djnz .byte
    ret
br_decimal_work: ds 4,0
br_entry_text: ds 26,0
