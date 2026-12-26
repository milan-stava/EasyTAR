    DEVICE ZXSPECTRUM48
    ORG 0
    jp mark_init
    jp mark_toggle
    jp mark_test
    jp mark_first
    jp mark_next
    jp mark_set
    jp mark_reset
    jp mark_interval_count
    jp browser_gui
    INCLUDE "mark.asm"
    INCLUDE "enumeration.asm"
    INCLUDE "entry_format.asm"
    INCLUDE "gui.asm"
    ASSERT $ <= #4000
    SAVEBIN "browser_resident.bin",0,$
