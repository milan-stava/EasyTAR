; Pack-only progress: each successful physical sector adds 1024*100.
; Divide incrementally by logical archive length; cap at 99 until commit.
; Archive limit #03fffc00 ensures accumulator cannot overflow 32 bits.
progress_start:
    xor a
    ld (progress_value),a
    ld (progress_shown),a
    ld hl,0
    ld (progress_acc),hl
    ld (progress_acc+2),hl
    ld a,1
    ld (progress_active),a
    ld a,22
    call ui_echo
    ld a,10
    call ui_echo
    xor a
    call ui_echo
    ld hl,progress_text
    ld a,(tree_mode)
    or a
    jr z,.label
    ld hl,progress_unpack_text
.label:
    call ui_print
    call progress_draw
    or a
    ret
progress_stop:
    xor a
    ld (progress_active),a
    ret
progress_done:
    call progress_stop
    ld a,100
    ld (progress_value),a
    call progress_draw
    or a
    ret
progress_sector:
    push af
    ld a,(progress_active)
    or a
    jp z,.inactive
    ld a,(progress_value)
    cp 99
    jp nc,.inactive
    push bc
    push de
    push hl
    push ix
    push iy
    ld hl,(progress_acc)
    ld de,#9000
    add hl,de
    ld (progress_acc),hl
    ld hl,(progress_acc+2)
    ld de,1
    adc hl,de
    ld (progress_acc+2),hl
.divide:
    ld hl,(progress_acc)
    ld de,(bs_out_length)
    ld a,(tree_mode)
    or a
    jr z,.low
    ld de,(tree_length)
.low:
    or a
    sbc hl,de
    ld c,l
    ld b,h
    ld hl,(progress_acc+2)
    ld de,(bs_out_length+2)
    push af
    ld a,(tree_mode)
    or a
    jr z,.high
    ld de,(tree_length+2)
.high:
    pop af
    sbc hl,de
    jr c,.display
    ld (progress_acc+2),hl
    ld (progress_acc),bc
    ld a,(progress_value)
    inc a
    ld (progress_value),a
    cp 99
    jr c,.divide
.display:
    ld a,(progress_shown)
    ld hl,progress_value
    cp (hl)
    jr z,.restore
    call progress_draw
.restore:
    pop iy
    pop ix
    pop hl
    pop de
    pop bc
.inactive:
    pop af
    ret
progress_draw:
    ld a,(progress_value)
    ld (progress_shown),a
    ld a,22
    call ui_echo
    ld a,10
    call ui_echo
    ld a,(tree_mode)
    or a
    ld a,9
    jr z,.column
    ld a,11
.column:
    call ui_echo
    ld a,(progress_value)
    ld b,'0'
.hundreds:
    cp 100
    jr c,.hready
    sub 100
    inc b
    jr .hundreds
.hready:
    push af
    ld a,b
    call ui_echo
    pop af
    ld b,'0'
.tens:
    cp 10
    jr c,.tready
    sub 10
    inc b
    jr .tens
.tready:
    push af
    ld a,b
    call ui_echo
    pop af
    add a,'0'
    call ui_echo
    ld a,'%'
    jp ui_echo
progress_text: db 'Packing: ',0
progress_unpack_text: db 'Depacking: ',0
progress_active: db 0
progress_value: db 0
progress_shown: db 0
progress_acc: ds 4,0
