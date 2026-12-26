; Experimental tree extraction. Exact component mapping, no reuse of old dirs.
; Workspace #E000..#FBDB: 255 records (parent,id,26-byte name).
tree_begin:
    ld a,#12
    call bs_call
    ccf
    ret c
    ld a,d
    ld (tree_root),a
    ld (tree_current),a
    ld (tree_cursor),hl
    ld hl,(bs_in_left)
    ld (tree_length),hl
    ld hl,(bs_in_left+2)
    ld (tree_length+2),hl
    xor a
    ld (tree_count),a
    ld a,1
    ld (tree_mode),a
    or a
    ret
tree_end:
    ld a,(tree_root)
    call tree_set
    jp c,.error
    ld bc,(tree_cursor)
    ld a,#15
    call bs_call
    ccf
    ret nc
.error:
    push af
    xor a
    ld (tree_mode),a
    call progress_stop
    pop af
    ret
tree_set:
    ld (tree_current),a
    ld e,a
    ld a,#14
    call bs_call
    ccf
    ret
; Preserve request registers across directory switching; restore target even on read error.
tree_read_call:
    push af
    ld a,(tree_mode)
    or a
    jp nz,.switch
    pop af
    jp bs_call
.switch:
    pop af
    push af
    push bc
    push de
    push hl
    push ix
    ld a,(unpack_source+1)
    ld e,a
    ld a,#14
    call bs_call
    jp nc,.bad
    pop ix
    pop hl
    pop de
    pop bc
    pop af
    call bs_call
    push af
    push bc
    push de
    push hl
    push ix
    ld a,(tree_current)
    ld e,a
    ld a,#14
    call bs_call
    jp nc,.bad
    pop ix
    pop hl
    pop de
    pop bc
    pop af
    ret
.bad:
    pop ix
    pop hl
    pop de
    pop bc
    pop af
    or a
    ret
; A=1 directory member, 0 file. USTAR prefix currently rejected.
tree_path:
    ld (tree_isdir),a
    ld a,(tar_header+345)
    or a
    jp nz,bs_file_error
    ld a,(tree_root)
    call tree_set
    ret c
    ld hl,tar_header
    ld (tree_ptr),hl
    ld a,100
    ld (tree_remaining),a
.component:
    ld hl,tree_name
    ld de,tree_name+1
    ld bc,25
    ld (hl),32
    ldir
    ld de,tree_name
    ld b,0
.char:
    ld a,(tree_remaining)
    or a
    jp z,.finish
    dec a
    ld (tree_remaining),a
    ld hl,(tree_ptr)
    ld a,(hl)
    inc hl
    ld (tree_ptr),hl
    or a
    jp z,.finish
    cp '/'
    jp z,.slash
    cp 92
    jp z,bs_file_error
    cp 33
    jp c,bs_file_error
    cp 127
    jp nc,bs_file_error
    ld c,a
    ld a,b
    cp 26
    jp nc,bs_file_error
    ld a,c
    ld (de),a
    inc de
    inc b
    jp .char
.slash:
    ld a,b
    or a
    jp z,bs_file_error
    call tree_validate
    ret c
    call tree_find_or_create
    ret c
    ld hl,(tree_ptr)
    ld a,(tree_remaining)
    or a
    jp z,.trailing
    ld a,(hl)
    or a
    jp nz,.component
.trailing:
    ld a,(tree_isdir)
    or a
    jp z,bs_file_error
    or a
    ret
.finish:
    ld a,b
    or a
    jp z,bs_file_error
    call tree_validate
    ret c
    ld a,(tree_isdir)
    or a
    jp nz,tree_find_or_create
    ld a,b
    cp 11
    jp nc,bs_file_error
    ld hl,tree_name
    ld de,bs_output_name
    ld bc,10
    ldir
    or a
    ret
tree_validate:
    ld a,(tree_name)
    cp '.'
    jp nz,.ok
    ld a,b
    cp 1
    jp z,bs_file_error
    cp 2
    jp nz,.ok
    ld a,(tree_name+1)
    cp '.'
    jp z,bs_file_error
.ok:
    or a
    ret
tree_find_or_create:
    ld a,(tree_current)
    ld (tree_parent),a
    ld ix,#e000
    ld a,(tree_count)
    ld b,a
    or a
    jp z,.new
.scan:
    ld a,(tree_parent)
    cp (ix+0)
    jp nz,.next
    push bc
    push ix
    pop hl
    inc hl
    inc hl
    ld de,tree_name
    ld b,26
.compare:
    ld a,(de)
    cp (hl)
    jp nz,.different
    inc de
    inc hl
    djnz .compare
    pop bc
    ld a,(ix+1)
    jp tree_set
.different:
    pop bc
.next:
    ld de,28
    add ix,de
    djnz .scan
.new:
    ld a,(tree_count)
    cp 255
    jp z,bs_file_error
    ld (tree_record),ix
    ld a,1
.probe:
    ld (tree_candidate),a
    call tree_set
    ret c
    ld a,#18
    call bs_call
    ccf
    ret c
    ld a,d
    or e
    jp z,.free
    ld a,(tree_candidate)
    inc a
    jp nz,.probe
    jp bs_file_error
.free:
    ; Refuse existing names rather than overwrite or merge. SEADX is global.
    ld hl,tree_name
    ld a,#1a
    call bs_call
    jp nc,.error
    jp z,.error
    ld a,(tree_candidate)
    call tree_set
    ret c
    ld hl,tree_header
    ld de,tree_header+1
    ld bc,31
    ld (hl),0
    ldir
    ld a,#80
    ld (tree_header),a
    ld ix,tree_header
    ld a,#26
    call bs_call
    jp nc,.error
    ld (tree_temp),hl
    ld bc,0
    ld ix,tree_header
    ld a,#16
    call bs_call
    jp nc,.error
    jp z,.error
    ld a,(tree_parent)
    ld (tree_header+5),a
    ld hl,tree_name
    ld de,tree_header+6
    ld bc,26
    ldir
    ld ix,tree_header
    ld hl,0
    ld a,#1b
    call bs_call
    jp nc,.error
    ld bc,(tree_temp)
    ld a,b
    or c
    jp z,.error
    ld a,#28
    call bs_call
    jp nc,.error
    ld ix,(tree_record)
    ld a,(tree_parent)
    ld (ix+0),a
    ld a,(tree_candidate)
    ld (ix+1),a
    push ix
    pop hl
    inc hl
    inc hl
    ex de,hl
    ld hl,tree_name
    ld bc,26
    ldir
    ld hl,tree_count
    inc (hl)
    ld a,(tree_candidate)
    jp tree_set
.error:
    scf
    ret
; 16-sector shared buffer. If archive cursor is halfway through a sector,
; prepend its remaining 512 bytes and retain the final 512 for next read.
unpack_fast:
    ld hl,(copy_left+2)
    ld a,h
    or l
    jp nz,.size
    ld hl,(copy_left)
    ld de,16384
    or a
    sbc hl,de
    jp c,.skip
.size:
    ld hl,(bs_out_used)
    ld a,h
    or l
    jp nz,.skip
    ld hl,(bs_in_used)
    ld a,l
    or a
    jp nz,.skip
    ld a,h
    cp 4
    jp z,.aligned
    cp 2
    jp nz,.skip
    ; Need 16 additional physical sectors (including 512 bytes lookahead).
    ld hl,(bs_in_left+2)
    ld a,h
    or l
    jp nz,.half
    ld hl,(bs_in_left)
    ld de,16896
    or a
    sbc hl,de
    jp c,.skip
.half:
    ld hl,bs_in_buffer+512
    ld de,fast_buffer
    ld bc,512
    ldir
    ld ix,fast_buffer+512
    jp .read
.aligned:
    ld ix,fast_buffer
.read:
    ld hl,(bs_in_id)
    ld bc,(bs_in_sector)
    ld e,16
    ld a,#22
    call tree_read_call
    ccf
    ret c
    ld hl,(bs_in_sector)
    ld de,16
    add hl,de
    ld (bs_in_sector),hl
    ld ix,fast_buffer
    ld hl,(bs_out_id)
    ld bc,(bs_out_sector)
    ld e,16
    ld a,#25
    call bs_call
    ccf
    ret c
    ld hl,(bs_out_sector)
    ld de,16
    add hl,de
    ld (bs_out_sector),hl
    ld hl,(bs_in_used)
    ld a,h
    cp 2
    jp nz,.account
    ld hl,fast_buffer+16384
    ld de,bs_in_buffer+512
    ld bc,512
    ldir
.account:
    ld bc,16384
    ld (copy_chunk),bc
    ld hl,bs_in_left
    call copy_sub32
    ret c
    ld hl,bs_out_left
    call copy_sub32
    ret c
    ld hl,copy_left
    call copy_sub32
    ret c
    ld b,16
.progress:
    call progress_sector
    djnz .progress
    ld a,1
    or a
    ret
.skip:
    xor a
    ret
tree_mode: db 0
tree_root: db 0
tree_current: db 0
tree_parent: db 0
tree_candidate: db 0
tree_count: db 0
tree_isdir: db 0
tree_remaining: db 0
tree_ptr: dw 0
tree_record: dw 0
tree_temp: dw 0
tree_cursor: dw 0
tree_length: ds 4,0
tree_name: ds 27,0
tree_header: ds 32,0
