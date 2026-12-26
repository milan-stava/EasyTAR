; SjASMPlus. HL=file ID, 0..65535. A=0 success, A=1 full.
; mark_test: carry if selected. AF, BC, DE, HL, IX volatile; IY preserved.
MARK_CAP EQU 64
mark_init:
    ld hl,0
    ld (mark_count),hl
    ret
; Locate first interval whose end >= ID. IX points to interval or end.
; BC = number of intervals from IX onwards. DE = ID.
mark_locate:
    ex de,hl
    ld ix,mark_table
    ld bc,(mark_count)
.loop:
    ld a,b
    or c
    ret z
    ld l,(ix+2)
    ld h,(ix+3)
    or a
    sbc hl,de
    ret nc
    inc ix
    inc ix
    inc ix
    inc ix
    dec bc
    jr .loop
mark_test:
    call mark_locate
    ld a,b
    or c
    ret z
    ld l,(ix+0)
    ld h,(ix+1)
    ex de,hl
    or a
    sbc hl,de
    ccf
    ret
; Toggle using located interval. Save ID across moves.
mark_toggle:
    ld (mark_id),hl
    call mark_locate
    ld a,b
    or c
    jp z,mark_add
    ld l,(ix+0)
    ld h,(ix+1)
    or a
    sbc hl,de
    jp c,mark_remove
    jp z,mark_remove
mark_add:
    ; Determine adjacency to right and left, avoiding wrap.
    xor a
    ld (mark_right),a
    ld (mark_left),a
    ld a,b
    or c
    jr z,.left
    ld hl,(mark_id)
    inc hl
    ld a,h
    or l
    jr z,.left
    ld e,(ix+0)
    ld d,(ix+1)
    or a
    sbc hl,de
    jr nz,.left
    ld a,1
    ld (mark_right),a
.left:
    push ix
    pop hl
    ld de,mark_table
    or a
    sbc hl,de
    jr z,.decide
    ld hl,(mark_id)
    ld a,h
    or l
    jr z,.decide
    dec hl
    ld e,(ix-2)
    ld d,(ix-1)
    or a
    sbc hl,de
    jr nz,.decide
    ld a,1
    ld (mark_left),a
.decide:
    ld a,(mark_left)
    or a
    jr z,.rightonly
    ld a,(mark_right)
    or a
    jr z,.extendleft
    ld a,(ix+2)
    ld (ix-2),a
    ld a,(ix+3)
    ld (ix-1),a
    jp mark_delete
.extendleft:
    ld hl,(mark_id)
    ld (ix-2),l
    ld (ix-1),h
    xor a
    ret
.rightonly:
    ld a,(mark_right)
    or a
    jr z,.new
    ld hl,(mark_id)
    ld (ix+0),l
    ld (ix+1),h
    xor a
    ret
.new:
    call mark_insert
    ret nz
    ld hl,(mark_id)
    ld (ix+0),l
    ld (ix+1),h
    ld (ix+2),l
    ld (ix+3),h
    xor a
    ret
mark_remove:
    ld hl,(mark_id)
    ld e,(ix+0)
    ld d,(ix+1)
    or a
    sbc hl,de
    jr nz,.notfirst
    ld hl,(mark_id)
    ld e,(ix+2)
    ld d,(ix+3)
    or a
    sbc hl,de
    jp z,mark_delete
    ld hl,(mark_id)
    inc hl
    ld (ix+0),l
    ld (ix+1),h
    xor a
    ret
.notfirst:
    ld hl,(mark_id)
    ld e,(ix+2)
    ld d,(ix+3)
    or a
    sbc hl,de
    jr nz,.split
    ld hl,(mark_id)
    dec hl
    ld (ix+2),l
    ld (ix+3),h
    xor a
    ret
.split:
    ; Insert before original; original moves right. No change on full.
    call mark_insert
    ret nz
    ld a,(ix+4)
    ld (ix+0),a
    ld a,(ix+5)
    ld (ix+1),a
    ld hl,(mark_id)
    dec hl
    ld (ix+2),l
    ld (ix+3),h
    inc hl
    inc hl
    ld (ix+4),l
    ld (ix+5),h
    xor a
    ret
; Insert four bytes at IX, BC=remaining intervals.
mark_insert:
    ld hl,(mark_count)
    ld de,MARK_CAP
    or a
    sbc hl,de
    jr c,.room
    ld a,1
    or a
    ret
.room:
    ld hl,(mark_count)
    inc hl
    ld (mark_count),hl
    ld a,b
    or c
    ret z
    sla c
    rl b
    sla c
    rl b
    push ix
    pop hl
    add hl,bc
    dec hl
    push hl
    pop de
    inc de
    inc de
    inc de
    inc de
    lddr
    xor a
    ret
mark_delete:
    ld hl,(mark_count)
    dec hl
    ld (mark_count),hl
    dec bc
    ld a,b
    or c
    ret z
    sla c
    rl b
    sla c
    rl b
    push ix
    pop de
    push ix
    pop hl
    inc hl
    inc hl
    inc hl
    inc hl
    ldir
    xor a
    ret
mark_count: dw 0
mark_id: dw 0
mark_left: db 0
mark_right: db 0
mark_table: ds MARK_CAP*4,0

; HL=ID. Idempotent operations, A=0 success, A=1 capacity exhausted.
mark_set:
    push hl
    call mark_test
    pop hl
    jr nc,mark_set_change
    xor a
    ret
mark_set_change:
    jp mark_toggle
mark_reset:
    push hl
    call mark_test
    pop hl
    jr c,mark_reset_change
    xor a
    ret
mark_reset_change:
    jp mark_toggle
; HL=number of occupied intervals.
mark_interval_count:
    ld hl,(mark_count)
    ret
