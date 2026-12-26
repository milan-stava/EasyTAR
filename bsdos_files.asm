; EasyTAR 0.3 - file lifecycle, based on SARAH BSDOS calls.
; All routines return carry on error. Names are exactly 10 padded bytes.
; Input and output have independent IDs. Never overwrite an existing file.
bs_open_input:
    ld hl,bs_input_name
    ld e,#ff
    ld a,#19
    call bs_call
    jp nz,bs_file_error
    ld a,#12
    call bs_call
    ld b,h
    ld c,l
bs_open_id:
    ld (bs_in_id),bc
    ld ix,bs_input_header
    ld a,#16
    call bs_call
    ccf
    ret c
    ld a,(bs_input_header)
    and #a0
    cp #a0
    jp nz,bs_file_error
    ld hl,(bs_input_header+24)
    ld (bs_in_left),hl
    ld hl,(bs_input_header+26)
    ld (bs_in_left+2),hl
    ld hl,(bs_in_left+2)
    ld de,#03ff
    or a
    sbc hl,de
    jr c,.input_ok
    jp nz,bs_file_error
    ld hl,(bs_in_left)
    ld de,#fc00
    or a
    sbc hl,de
    jp c,.input_ok
    jp nz,bs_file_error
.input_ok:
    call bs_reset_input
    or a
    ret
bs_file_error:
    scf
    ret
; bs_out_length must be set before create. Refuse >65535 sectors.
bs_create_output:
    ld a,(bs_pending)
    or a
    jp nz,bs_file_error
    ld hl,(bs_out_length+2)
    ld de,#03ff
    or a
    sbc hl,de
    jr c,.size_ok
    jp nz,bs_file_error
    ld hl,(bs_out_length)
    ld de,#fc00
    or a
    sbc hl,de
    jr c,.size_ok
    jp nz,bs_file_error
.size_ok:
    ld hl,bs_output_name
    ld e,#ff
    ld a,#19
    call bs_call
    jp z,bs_file_error
    ld hl,bs_output_name
    ld de,bs_output_header+6
    ld bc,10
    ldir
    ld hl,(bs_out_length)
    ld (bs_output_header+16),hl
    ld (bs_output_header+24),hl
    ld (bs_out_left),hl
    ld hl,(bs_out_length+2)
    ld (bs_output_header+26),hl
    ld (bs_out_left+2),hl
    ld a,#80
    ld (bs_output_header),a
    ld ix,bs_output_header
    ld a,#26
    call bs_call
    ccf
    ret c
    ld (bs_out_id),hl
    ld a,1
    ld (bs_pending),a
    call bs_reset_output
    or a
    ret
; Publish only after all logical bytes written and physical buffer flushed.
bs_commit_output:
    ld a,(bs_pending)
    or a
    jp z,bs_file_error
    ld hl,(bs_out_left)
    ld de,(bs_out_left+2)
    ld a,h
    or l
    or d
    or e
    jp nz,bs_file_error
    call bs_flush
    ret c
    ld bc,(bs_out_id)
    ld ix,bs_output_header
    ld a,#16
    call bs_call
    ccf
    ret c
    ld a,#b0
    ld (bs_output_header),a
    ld hl,(bs_out_id)
    ld ix,bs_output_header
    ld a,#1b
    call bs_call
    ccf
    ret c
    xor a
    ld (bs_pending),a
    ret
; Delete only the newly created, unpublished output ID.
bs_abort_output:
    ld a,(bs_pending)
    or a
    ret z
    ld bc,(bs_out_id)
    ld a,#28
    call bs_call
    ccf
    ret c
    xor a
    ld (bs_pending),a
    ret
bs_input_name: ds 10,32
bs_output_name: ds 10,32
bs_input_header: ds 32,0
bs_output_header:
    db #80
    ds 4,0
    db 3
    ds 10,32
    dw 0,#8000,0,0
    ds 4,0
    db #ff,0
    dw 0
bs_out_length: ds 4,0
bs_pending: db 0
