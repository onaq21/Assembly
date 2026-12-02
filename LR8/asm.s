        .text
        .global getKey, sysOpen, sysRead, sysWrite, sysClose, sysUnlink
        .global caesar, substitution, transposition

getKey: 
        sub     sp, sp, #96
        mov     x0, #0
        mov     x1, #0x5401 
        mov     x2, sp
        mov     x8, #29
        svc     #0

        ldp     x9, x10, [sp]
        ldp     x11, x12, [sp, #16]
        ldr     w13, [sp, #32]
        stp     x9, x10, [sp, #40]
        stp     x11, x12, [sp, #56]
        str     w13, [sp, #72]

        ldr     w9, [sp, #52]
        mov     w10, #10
        bic     w9, w9, w10
        str     w9, [sp, #52]
        strb    wzr, [sp, #62]
        mov     w9, #1
        strb    w9, [sp, #63]

        mov     x0, #0
        mov     x1, #0x5402
        add     x2, sp, #40
        mov     x8, #29
        svc     #0

        str     xzr, [sp, #80]
        mov     x0, #0
        add     x1, sp, #80
        mov     x2, #1
        mov     x8, #63
        svc     #0
        mov     x14, x0

        mov     x0, #0
        mov     x1, #0x5402
        mov     x2, sp
        mov     x8, #29
        svc     #0

        ldrb    w0, [sp, #80]
        cmp     x14, #1
        b.eq    1f
        mov     w0, #-1
1:      add     sp, sp, #96
        ret

sysOpen:
        mov     x3, x2
        mov     x2, x1
        mov     x1, x0
        mov     x0, #-100
        mov     x8, #56
        svc     #0
        ret
sysRead:
        mov     x8, #63
        svc     #0
        ret
sysWrite:
        mov     x8, #64
        svc     #0
        ret
sysClose:
        mov     x8, #57
        svc     #0
        ret
sysUnlink:
        mov     x1, x0
        mov     x0, #-100
        mov     x2, #0
        mov     x8, #35
        svc     #0
        ret

caesar:
        mov     w9, #0
        mov     x10, #0
1:      cmp     x10, x4
        b.hs    2f
        ldrb    w11, [x3, x10]
        add     w9, w9, w11
        add     x10, x10, #1
        b       1b
2:      cbz     w5, 3f
        neg     w9, w9
3:      cbz     x2, 4f
        ldrb    w11, [x0], #1
        add     w11, w11, w9
        strb    w11, [x1], #1
        sub     x2, x2, #1
        b       3b
4:      ret

substitution:
        sub     sp, sp, #512
        mov     x9, #0
1:      strb    w9, [sp, x9]
        add     x9, x9, #1
        cmp     x9, #256
        b.lo    1b

        mov     x9, #0
        mov     w10, #0
2:      udiv    x11, x9, x4
        msub    x11, x11, x4, x9
        ldrb    w12, [x3, x11]
        ldrb    w13, [sp, x9]
        add     w10, w10, w13
        add     w10, w10, w12
        and     w10, w10, #255
        ldrb    w14, [sp, x10]
        strb    w14, [sp, x9]
        strb    w13, [sp, x10]
        add     x9, x9, #1
        cmp     x9, #256
        b.lo    2b

        add     x15, sp, #256
        mov     x9, #0
3:      ldrb    w13, [sp, x9]
        strb    w9, [x15, x13]
        add     x9, x9, #1
        cmp     x9, #256
        b.lo    3b

        mov     x16, sp
        cmp     w5, #0
        csel    x16, x16, x15, eq
4:      cbz     x2, 5f
        ldrb    w9, [x0], #1
        ldrb    w10, [x16, x9]
        strb    w10, [x1], #1
        sub     x2, x2, #1
        b       4b
5:      add     sp, sp, #512
        ret

transposition:
        mov     w9, #0
        mov     x10, #0
1:      cmp     x10, x4
        b.hs    2f
        ldrb    w11, [x3, x10]
        add     w9, w9, w11
        add     x10, x10, #1
        b       1b
2:      mov     w10, #7
        udiv    w11, w9, w10
        msub    w9, w11, w10, w9
        add     x9, x9, #2
        mov     x10, #0
        mov     x11, #0
3:      cmp     x10, x9
        b.hs    7f
        mov     x12, x10
4:      cmp     x12, x2
        b.hs    6f
        cbnz    w5, 5f
        ldrb    w13, [x0, x12]
        strb    w13, [x1, x11]
        b       8f
5:      ldrb    w13, [x0, x11]
        strb    w13, [x1, x12]
8:      add     x11, x11, #1
        add     x12, x12, x9
        b       4b
6:      add     x10, x10, #1
        b       3b
7:      ret
        .section .note.GNU-stack,"",%progbits