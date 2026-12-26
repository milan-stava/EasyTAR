    DEVICE ZXSPECTRUM48
    ORG #a400
    jp ui_start
fast_buffer EQU #6000
    ASSERT fast_buffer+16896 <= #a400
    INCLUDE "browser_adapter.asm"
    INCLUDE "tar_header.asm"
    INCLUDE "tar_read.asm"
    INCLUDE "bsdos_stream.asm"
    INCLUDE "bsdos_files.asm"
    INCLUDE "tar_transfer.asm"
    INCLUDE "tar_jobs.asm"
    INCLUDE "unpack_tree.asm"
    INCLUDE "gui.asm"
    INCLUDE "progress.asm"
    ASSERT $ <= #c000
    ORG #c100
browser_image: INCBIN "browser_resident.bin"
browser_image_end:
gateway_image: INCBIN "reloc_gateway.bin"
gateway_image_end:
    ASSERT $ <= #e000
    EMPTYTAP "EasyTAR10A2.tap"
    SAVETAP "EasyTAR10A2.tap",CODE,"EasyTAR10A2",#a400,$-#a400
