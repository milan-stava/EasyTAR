; Alpha 5 unchanged. Gateway lives at C000, image at C100.
; All paging calls execute in stable ZX RAM, never read port 17.
browser_select:
    xor a
    call browser_dialog
    ret c
    jp browser_first
browser_dialog:
    ld (browser_mode),a
    di
    push ix
    push iy
    ld hl,gateway_image
    ld de,#c000
    ld bc,gateway_image_end-gateway_image
    ldir
    call #c000
    ld hl,browser_image
    ld bc,browser_image_end-browser_image
    call #c009
    call #c00c
    push hl
    pop ix
    ld hl,#c003
    ld a,(browser_mode)
    call #c006
    pop iy
    pop ix
    ei
    or a
    jr nz,.bad
    ret
.bad:
    scf
    ret
browser_first:
    di
    push ix
    push iy
    ld a,#6e
    out (#17),a
    call #0009
    jr browser_return
browser_next:
    di
    push ix
    push iy
    ld a,#6e
    out (#17),a
    call #000c
browser_return:
    push af
    ld a,#40
    out (#17),a
    pop af
    pop iy
    pop ix
    ei
    ret

browser_mode: db 0
