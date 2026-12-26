; EasyTAR 0.4: job layer. Carry = error.
; Fixed list of up to 32 BSDOS names (10 bytes, space padded).
; Set bs_output_name before pack; bs_input_name before unpack.
; No overwrite; unpack only flat regular files with safe names.
job_pack:
    call browser_first
    ret c
    ld hl,1024
    ld (bs_out_length),hl
    ld hl,0
    ld (bs_out_length+2),hl
    call job_reset
    ret c
.size_loop:
    call job_open
    ret c
    call tar_padding
    ld de,512
    add hl,de
    ld de,(tar_size)
    add hl,de
    ld de,(tar_size+2)
    jp nc,.add
    inc de
    ld a,d
    or e
    jp z,bs_file_error
.add:
    or a
    ld bc,(bs_out_length)
    add hl,bc
    ld (bs_out_length),hl
    ex de,hl
    ld bc,(bs_out_length+2)
    adc hl,bc
    jp c,bs_file_error
    ld (bs_out_length+2),hl
    call job_advance
    jp nc,.size_loop
    ld a,3
    ld (bs_output_header+5),a
    call bs_create_output
    ret c
    call progress_start
    call job_reset
    jp c,job_fail
.pack_loop:
    call job_open
    jp c,job_fail
    call tar_pack_member
    jp c,job_fail
    call job_advance
    jp nc,.pack_loop
    call tar_finish_archive
    jp c,job_fail
    call bs_commit_output
    jp c,job_fail
    jp progress_done
job_fail:
    call progress_stop
    call bs_abort_output
    scf
    ret
job_reset:
    call browser_first
    ld (job_id),hl
    ret
job_advance:
    ld hl,(job_id)
    call browser_next
    ld (job_id),hl
    ret
job_open:
    ld bc,(job_id)
    call bs_open_id
    ret c
    ld hl,bs_input_header+6
    ld de,bs_input_name
    ld bc,10
    ldir
    ld hl,(bs_in_left)
    ld (tar_size),hl
    ld hl,(bs_in_left+2)
    ld (tar_size+2),hl
    ld hl,bs_input_name
    ld de,tar_name
    ld bc,10
    ldir
    xor a
    ld (de),a
    ex de,hl
    ld b,10
.trim:
    dec hl
    ld a,(hl)
    cp 32
    jp nz,.valid
    ld (hl),0
    djnz .trim
    jp bs_file_error
.valid:
    or a
    ret
; Extract all regular members. Reject unsupported entries rather than
; silently flattening paths or losing metadata. Require two zero blocks.
job_unpack:
    ; Source ID and length already opened before target selection.
    call tree_begin
    ret c
    call progress_start
.next:
    call tar_next_header
    jp c,.fail
    cp 1
    jp z,.end
    cp 3
    jp z,.directory
    or a
    jp nz,.fail
    xor a
    call tree_path
    jp c,.fail
    ld hl,(tar_size)
    ld (bs_out_length),hl
    ld hl,(tar_size+2)
    ld (bs_out_length+2),hl
    ld hl,bs_output_name
    call name_extension
    cp 9
    jr nz,.type_ok
    ld a,3
.type_ok:
    ld (bs_output_header+5),a
    call bs_create_output
    jp c,.fail
    call tar_unpack_member
    jp c,.fail
    call bs_commit_output
    jp c,.fail
    jp .next
.directory:
    ld hl,(tar_size)
    ld de,(tar_size+2)
    ld a,h
    or l
    or d
    or e
    jp nz,.fail
    ld a,1
    call tree_path
    jp c,.fail
    jp .next
.end:
    call tar_next_header
    jp c,.fail
    cp 1
    jp nz,.fail
    call tree_end
    ret c
    call progress_done
    xor a
    ld (tree_mode),a
    ret
.fail:
    call job_fail
    call tree_end
    xor a
    ld (tree_mode),a
    scf
    ret
job_id: dw 0

; HL=10-byte padded name. A=0 BASIC,3 CODE,6 TAP,7 SNA,8 Z80,9 TAR (internal only).
name_extension:
    ld de,9
    add hl,de
    ld b,7
.trim:
    ld a,(hl)
    cp 32
    jr nz,.suffix
    dec hl
    djnz .trim
    jr .default
.suffix:
    dec hl
    dec hl
    dec hl
    ld a,(hl)
    cp '.'
    jr nz,.default
    inc hl
    ld de,ext_work
    ld b,3
.copy:
    ld a,(hl)
    cp 'a'
    jr c,.store
    cp 'z'+1
    jr nc,.store
    sub 32
.store:
    ld (de),a
    inc hl
    inc de
    djnz .copy
    ld hl,ext_table
    ld b,5
.entry:
    push bc
    ld de,ext_work
    ld b,3
.compare:
    ld a,(de)
    cp (hl)
    jr nz,.miss
    inc hl
    inc de
    djnz .compare
    ld a,(hl)
    pop bc
    ret
.miss:
    inc hl
    djnz .miss
    inc hl
    pop bc
    djnz .entry
.default:
    ld a,3
    ret
ext_table: db "BAS",0,"TAP",6,"SNA",7,"Z80",8,"TAR",9
ext_work: ds 3,0
