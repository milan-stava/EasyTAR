; HL=BSDOS gateway, IX=shared 32-byte buffer. DI, stack in ZX RAM.
browser_gui:
    ld (select_mode),a
    ld (service+1),hl
    ld (header_ptr),ix
    call mark_init
    ld a,(select_mode)
    or a
    jr nz,reload_context
    ld e,1
    ld a,#13
    call service
reload_context:
    ld a,#10
    call service
    jp nc,gui_error
    ld a,#12
    call service
    jp nc,gui_error
    ld (context),de
    call mark_init
    ld hl,0
    ld (total_bytes),hl
    ld (total_bytes+2),hl
    ld a,#18
    call service
    jp nc,gui_error
    ld (limit),de
    ld hl,1
    ld (top),hl
    xor a
    ld (cursor_index),a
    ld hl,0
    ld (selected_count),hl
redraw:
    call clear_screen
    ld hl,#0000
    ld de,title_text
    call print
    ld hl,#0200
    ld de,columns_text
    call print
    ld hl,#1600
    ld de,help_text
    ld a,(select_mode)
    or a
    jr z,.help
    ld de,help_file
    cp 1
    jr z,.help
    ld de,help_dir
.help:
    call print
    ld hl,#1700
    ld de,help2_text
    call print
    call show_count
    call show_context
    ld h,0
    ld a,#46
    call row_attr
    ld h,2
    ld a,#45
    call row_attr
redraw_list:
    ; Clear only character rows 4..19, including their attributes.
    ld h,4
.clear_rows:
    push hl
    ld a,h
    and 7
    rrca
    rrca
    rrca
    ld l,a
    ld a,h
    and #18
    or #40
    ld h,a
    ld b,8
.scan:
    push bc
    push hl
    ld b,32
    xor a
.bytes:
    ld (hl),a
    inc hl
    djnz .bytes
    pop hl
    inc h
    pop bc
    djnz .scan
    pop hl
    push hl
    ld a,#47
    call row_attr
    pop hl
    inc h
    ld a,h
    cp 20
    jr c,.clear_rows
    xor a
    ld (row_index),a
    ld hl,(top)
    ld (entry_id),hl
row_loop:
    ld hl,(entry_id)
    ld de,(limit)
    or a
    sbc hl,de
    jr c,.read
    jp nz,list_done
.read:
    ld bc,(entry_id)
    ld ix,(header_ptr)
    ld a,#16
    call service
    jp nc,gui_error
    jp z,list_done
    ld hl,(header_ptr)
    bit 7,(hl)
    jp z,skip_entry
    ld de,br_header
    ld bc,32
    ldir
    ld a,(row_index)
    call size_address
    ex de,hl
    ld hl,br_header+24
    ld bc,4
    ldir
    ld a,(row_index)
    call row_address
    ld de,(entry_id)
    ld (hl),e
    inc hl
    ld (hl),d
    call br_format_entry
    ld a,(row_index)
    add a,4
    ld h,a
    ld l,4
    ld de,br_entry_text
    call print
    ld hl,(entry_id)
    call mark_test
    jr nc,.cursor
    ld a,(row_index)
    add a,4
    ld h,a
    ld l,2
    ld a,'*'
    call glyph
.cursor:
next_row:
    ld a,(row_index)
    inc a
    ld (row_index),a
    cp 16
    jr z,list_done
skip_entry:
    ld hl,(entry_id)
    inc hl
    ld (entry_id),hl
    ld a,h
    or l
    jp nz,row_loop
list_done:
    ld a,(row_index)
    or a
    jr z,.empty
    ld b,a
    ld a,(cursor_index)
    cp b
    jr c,.ok
    ld a,b
    dec a
    ld (cursor_index),a
.ok:
    call highlight
.empty:
wait_key:
    call key_repeat
    or a
    jr z,wait_key
    cp 'O'
    jp z,change_disk
    cp 'P'
    jp z,change_dir
    cp 7
    jp z,exit_gui
    cp 13
    jp z,select_enter
    cp 32
    jr nz,.navigation
    ld a,(select_mode)
    or a
    jp z,toggle
    jr wait_key
.navigation:
    cp 11
    jp z,up
    cp 10
    jp z,down
    cp 8
    jp z,page_up
    cp 9
    jp z,page_down
    jr wait_key
select_enter:
    ld a,(select_mode)
    or a
    jp z,wait_key
    cp 2
    jr z,.directory
    ld a,(row_index)
    or a
    jp z,wait_key
    call current_id
    xor a
    ret
.directory:
    ld hl,0
    xor a
    ret
exit_gui:
    ld a,(select_mode)
    or a
    ret z
    ld a,1
    ret
toggle:
    ld a,(row_index)
    or a
    jp z,wait_key
    call current_id
    call mark_toggle
    or a
    jp nz,wait_key
    call current_id
    call mark_test
    ld hl,(selected_count)
    ld a,' '
    jr nc,.removed
    inc hl
    push hl
    call add_size
    pop hl
    ld a,'*'
    jr .update
.removed:
    dec hl
    push hl
    call sub_size
    pop hl
.update:
    ld (selected_count),hl
    push af
    call cursor_row
    ld l,2
    pop af
    call glyph
    call show_count
    jp down
up:
    ld a,(row_index)
    or a
    jp z,wait_key
    ld a,(cursor_index)
    or a
    jp z,page_up
    call unhighlight
    ld hl,cursor_index
    dec (hl)
    jp moved
down:
    ld a,(row_index)
    or a
    jp z,wait_key
    ld b,a
    ld a,(cursor_index)
    inc a
    cp b
    jp nc,page_down
    call unhighlight
    ld hl,cursor_index
    inc (hl)
moved:
    call highlight
    jp wait_key
page_down:
    ld a,(row_index)
    or a
    jp z,wait_key
    dec a
    call row_address
    ld e,(hl)
    inc hl
    ld d,(hl)
    ex de,hl
.find:
    inc hl
    ld a,h
    or l
    jp z,wait_key
    call valid_id
    jp nc,wait_key
    jr z,.find
    ld (top),hl
    xor a
    ld (cursor_index),a
    jp redraw_list
page_up:
    ld hl,(top)
    ld b,16
    ld de,0
    ld (previous_top),de
.find:
    dec hl
    ld a,h
    or l
    jr z,.done
    push bc
    call valid_id
    pop bc
    jp nc,gui_error
    jr z,.find
    ld (previous_top),hl
    djnz .find
.done:
    ld hl,(previous_top)
    ld a,h
    or l
    jp z,wait_key
    ld (top),hl
    xor a
    ld (cursor_index),a
    jp redraw_list
; HL preserved, CY=readable, NZ=live, Z=deleted.
valid_id:
    push hl
    ld de,(limit)
    or a
    sbc hl,de
    pop hl
    jr c,.read
    jr z,.read
    or a
    ret
.read:
    push hl
    ld b,h
    ld c,l
    ld ix,(header_ptr)
    ld a,#16
    call service
    pop hl
    ret nc
    jr z,.end
    push hl
    ld hl,(header_ptr)
    bit 7,(hl)
    pop hl
    scf
    ret
.end:
    or a
    ret
row_address:
    ld l,a
    ld h,0
    add hl,hl
    ld de,row_ids
    add hl,de
    ret
current_id:
    ld a,(cursor_index)
    call row_address
    ld e,(hl)
    inc hl
    ld d,(hl)
    ex de,hl
    ret
unhighlight:
    call cursor_row
    ld a,#47
    jp row_attr
cursor_row:
    ld a,(cursor_index)
    add a,4
    ld h,a
    ld l,0
    ret
highlight:
    call cursor_row
    ld a,#78
    jp row_attr
; H=character row, A=attribute. Only 32 attribute bytes.
row_attr:
    push af
    ld l,h
    ld h,0
    add hl,hl
    add hl,hl
    add hl,hl
    add hl,hl
    add hl,hl
    ld de,#5800
    add hl,de
    pop af
    ld b,32
.loop:
    ld (hl),a
    inc hl
    djnz .loop
    ret
show_count:
    ld hl,(selected_count)
    ld de,count_digits
    ld bc,10000
    call count_digit
    ld bc,1000
    call count_digit
    ld bc,100
    call count_digit
    ld bc,10
    call count_digit
    ld a,l
    add a,'0'
    ld (de),a
    ld hl,#1500
    ld de,count_text
    call print
    ld hl,total_bytes
    ld de,br_decimal_work
    ld bc,4
    ldir
    ld hl,total_digits+9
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
    ld hl,total_digits
    ld b,9
.trim:
    ld a,(hl)
    cp '0'
    jr nz,.display
    ld (hl),' '
    inc hl
    djnz .trim
.display:
    ld hl,#1510
    ld de,total_text
    jp print
count_digit:
    ld a,'0'
.loop:
    or a
    sbc hl,bc
    jr c,.done
    inc a
    jr .loop
.done:
    add hl,bc
    ld (de),a
    inc de
    ret
gui_error:
    call clear_screen
    ld hl,0
    ld de,error_text
    call print
    jp wait_error
wait_error:
    call key
    cp 7
    jr nz,wait_error
    ld a,1
    ret
service: jp 0
header_ptr: dw 0
cursor_index: db 0
row_ids: ds 32,0
previous_top: dw 0
top: dw 1
limit: dw 0
entry_id: dw 0
old_top: dw 0
selected_count: dw 0
count_text: db "MARKED: "
count_digits: db "00000",0
row_index: db 0
br_header: ds 32,0
title_text: db "BSDOS DISK BROWSER 1.0 ALPHA 5",0
columns_text: db "    NAME       TYPE       BYTES",0
select_mode: db 0
help_file: db "ENTER SELECT FILE   CS+6/7 MOVE",0
help_dir: db "ENTER SELECT DIRECTORY   P CHANGE",0
help_text: db "CS+6/7 MOVE   CS+5/8 PAGE   SPACE MARK",0
help2_text: db "CS+1 EXIT   O DRIVE   P DIRECTORY",0
error_text: db "BSDOS ERROR - CS+1 TO EXIT",0
; Independent keyboard scan (active low). No ROM or interrupts.
key_repeat:
    call key
    ld hl,last_key
    cp (hl)
    jr z,.same
    ld (hl),a
    ld hl,repeat_count
    ld (hl),40
    ret
.same:
    or a
    ret z
    push af
    ld bc,1300
.delay:
    dec bc
    ld a,b
    or c
    jr nz,.delay
    ld hl,repeat_count
    dec (hl)
    jr z,.emit
    pop af
    xor a
    ret
.emit:
    ld (hl),8
    pop af
    ret
last_key: db 0
repeat_count: db 0
key:
    ld bc,#fefe
    in a,(c)
    bit 0,a
    jr nz,.space
    ld b,#f7
    in a,(c)
    bit 0,a
    jr z,.edit
    bit 4,a
    jr z,.left
    ld b,#ef
    in a,(c)
    bit 4,a
    jr z,.down
    bit 3,a
    jr z,.up
    bit 2,a
    jr z,.right
.space:
    ld bc,#dffe
    in a,(c)
    bit 1,a
    jr z,.o
    bit 0,a
    jr z,.p
    ld bc,#bffe
    in a,(c)
    bit 0,a
    jr z,.enter
    ld bc,#7ffe
    in a,(c)
    bit 0,a
    jr z,.sp
    xor a
    ret
.edit: ld a,7
    ret
.left: ld a,8
    ret
.right: ld a,9
    ret
.down: ld a,10
    ret
.up: ld a,11
    ret
.enter: ld a,13
    ret
.o: ld a,'O'
    ret
.p: ld a,'P'
    ret
.sp: ld a,32
    ret
clear_screen:
    ld hl,#4000
    ld de,#4001
    ld bc,6143
    ld (hl),0
    ldir
    ld hl,#5800
    ld de,#5801
    ld bc,767
    ld (hl),#47
    ldir
    ret
; HL=row:column, DE=zero terminated text. 4x8 glyphs.
print:
    ld a,(de)
    or a
    ret z
    push de
    call glyph
    pop de
    inc de
    inc l
    ld a,l
    cp 64
    jr c,print
    ret
glyph:
    push hl
    cp 32
    jr nc,.low
    ld a,32
.low:
    cp 128
    jr c,.high
    ld a,63
.high:
    sub 32
    ld e,a
    ld d,0
    ex de,hl
    add hl,hl
    add hl,hl
    add hl,hl
    ld bc,font
    add hl,bc
    ex de,hl
    ; HL original row/column, DE glyph
    ld a,l
    and 1
    ld (odd),a
    ld a,h
    and 7
    rrca
    rrca
    rrca
    ld c,a
    ld a,l
    srl a
    or c
    ld l,a
    ld a,h
    and #18
    or #40
    ld h,a
    ld b,8
.line:
    ld a,(de)
    and #0f
    ld c,a
    ld a,(odd)
    or a
    jr nz,.right
    ld a,c
    rlca
    rlca
    rlca
    rlca
    ld c,a
    ld a,(hl)
    and #0f
    jr .store
.right:
    ld a,(hl)
    and #f0
.store:
    or c
    ld (hl),a
    inc h
    inc de
    djnz .line
    pop hl
    ret
odd: db 0
font: INCBIN "font4x8.bin"

; Cache lengths for the visible rows; never use the last-read header for toggle.
size_address:
    ld l,a
    ld h,0
    add hl,hl
    add hl,hl
    ld de,row_sizes
    add hl,de
    ret
add_size:
    ld a,(cursor_index)
    call size_address
    ld de,total_bytes
    ld b,4
    or a
.loop:
    ld a,(de)
    adc a,(hl)
    ld (de),a
    inc hl
    inc de
    djnz .loop
    ret
sub_size:
    ld a,(cursor_index)
    call size_address
    ld de,total_bytes
    ld b,4
    or a
.loop:
    ld a,(de)
    sbc a,(hl)
    ld (de),a
    inc hl
    inc de
    djnz .loop
    ret
show_context:
    ld a,(context)
    ld de,drive_digits
    call byte_digits
    ld a,(context+1)
    ld de,dir_digits
    call byte_digits
    ld hl,#0100
    ld de,context_text
    jp print
byte_digits:
    ld l,a
    ld h,0
    ld bc,100
    call count_digit
    ld bc,10
    call count_digit
    ld a,l
    add a,'0'
    ld (de),a
    ret
change_disk:
    ld a,#13
    ld (change_service),a
    ld a,(context)
    jr choose
change_dir:
    ld a,#14
    ld (change_service),a
    ld a,(context+1)
choose:
    ld (choice),a
.show:
    ld a,(choice)
    ld de,choice_digits
    call byte_digits
    ld hl,#1400
    ld de,choice_text
    call print
.wait:
    call key_repeat
    cp 7
    jr z,.cancel
    cp 13
    jr z,.apply
    cp 11
    jr z,.inc
    cp 10
    jr z,.dec
    jr .wait
.inc:
    ld hl,choice
    inc (hl)
    jr .show
.dec:
    ld hl,choice
    dec (hl)
    jr .show
.cancel:
    ld hl,#1400
    ld de,blank_choice
    call print
    jp wait_key
.apply:
    ld a,(choice)
    ld e,a
    ld a,(change_service)
    cp #13
    jr nz,.directory
    call service
    ; SETDRV has no defined carry result; KUKNI validates the disk.
    ld a,#10
    call service
    jr nc,.restore
    jp reload_context
.directory:
    call service
    jr nc,.restore
    jp reload_context
.restore:
    ld a,(context)
    ld e,a
    ld a,#13
    call service
    ld a,#10
    call service
    jp nc,gui_error
    ld a,(context+1)
    ld e,a
    ld a,#14
    call service
    jp nc,gui_error
    ld hl,#1400
    ld de,change_error
    call print
    jp wait_key
context: dw 0
choice: db 0
change_service: db 0
context_text: db "DRIVE: "
drive_digits: db "000  DIR: "
dir_digits: db "000",0
choice_text: db "SELECT: "
choice_digits: db "000  UP/DOWN ENTER EDIT",0
blank_choice: ds 40,32
    db 0
change_error: db "INVALID DRIVE/DIR                       ",0
row_sizes: ds 64,0
total_bytes: ds 4,0
total_text: db "TOTAL BYTES: "
total_digits: db "0000000000",0
