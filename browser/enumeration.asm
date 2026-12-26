; Stateless enumeration of inclusive intervals.
; mark_first: carry set if empty; otherwise HL=first ID, carry clear.
mark_first:
    ld hl,(mark_count)
    ld a,h
    or l
    jr z,mark_enum_end
    ld hl,(mark_table)
    or a
    ret
; mark_next: HL=previous ID. Return next selected ID strictly greater.
; Carry set if no further ID. Clobbers AF,BC,DE,IX.
mark_next:
    inc hl
    ld a,h
    or l
    jr z,mark_enum_end
    call mark_locate
    ld a,b
    or c
    jr z,mark_enum_end
    ld l,(ix+0)
    ld h,(ix+1)
    or a
    sbc hl,de
    jr nc,.start
    ex de,hl
    or a
    ret
.start:
    ld l,(ix+0)
    ld h,(ix+1)
    or a
    ret
mark_enum_end:
    scf
    ret
