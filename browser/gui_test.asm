    DEVICE ZXSPECTRUM48
    ORG #8000
start:
    di
    push ix
    push iy
    ld hl,gateway_image
    ld de,#b000
    ld bc,gateway_end-gateway_image
    ldir
    call #b000
    ld hl,resident_image
    ld bc,resident_end-resident_image
    call #b009
    call #b00c
    push hl
    pop ix
    ld hl,#b003
    xor a
    call #b006
    pop iy
    pop ix
    ei
    ret
gateway_image: INCBIN "reloc_gateway.bin"
gateway_end:
resident_image: INCBIN "browser_resident.bin"
resident_end:
    ASSERT resident_end <= #b000
    EMPTYTAP "browser_gui.tap"
    SAVETAP "browser_gui.tap",CODE,"BSDOSGUI",start,resident_end-start
