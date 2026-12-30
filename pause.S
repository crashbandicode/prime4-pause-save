// Prime 4 1.1.0, pause save. Verified target build ID in build.py.
.text
.global pad, tick
pad:
 mov x22,x0
 adrp x8, scratch
 str x0,[x8,:lo12:scratch]
 b resume_pad
tick:
 ldr w8,[x19,#8]
 cmp w8,#3
 b.ne exit
 adrp x8,scratch
 add x8,x8,:lo12:scratch
 ldr x9,[x8]
 cbz x9,exit
 ldr w10,[x9,#0x2868]
 ldr w11,[x9,#0x2890]
 orr w10,w10,w11
 ldr w11,[x8,#16]
 str w10,[x8,#16]
 bic w11,w10,w11
 ldr w12,[x21,#0x6cc]
 tbnz w11,#11,request
 ldr w13,[x8,#24]
 cbnz w12,clear
 cbz w13,exit
 mov w14,#2
 str w14,[x8,#24]
 tst w11,#0x30
 b.eq exit
 tbz w10,#4,exit
 tbz w10,#5,exit
 ldr x14,[x21,#0x70]
 cbnz x14,exit
 ldr x14,[x19,#0x10]
 cbz x14,exit
 ldr x14,[x14,#8]
 cbz x14,exit
 add x14,x14,#0x7f,lsl #12
 ldr x15,[x14,#0x5d0]
 cbz x15,exit
 ldr x16,[x15,#0x1a0]
 cbz x16,exit
 ldr x17,[x16,#0x40]
 cbz x17,exit
 tbnz w10,#7,restore
 tbz w10,#6,exit
 mov x0,x19
 mov w1,#0
 add x2,x8,#32
 mov w9,#0x5150
 movk w9,#0x3553,lsl #16
 ldr w10,[x16,#28]
 ldr w11,[x16,#44]
 ldr w12,[x16,#60]
 stp w9,w10,[x2]
 stp w11,w12,[x2,#8]
 bl save_begin
 b exit
request:
 mov w13,#1
 str w13,[x8,#24]
 b exit
clear:
 tbz w13,#1,exit
 str wzr,[x8,#24]
exit:
 ldr x0,[x20,#0x70]!
 b resume_tick

restore:
 ldr w9,[x15,#0x4f8]
 cmn w9,#1
 b.ne exit
 mov w9,#2
 str w9,[x15,#0x4f8]
 str wzr,[x8,#24]
 b exit

actor_hook:
 ldr x9,[x0,#32]
 adrp x10,scratch
 add x10,x10,:lo12:scratch
 stp x9,x8,[x10,#72]
 b actor_resume
body_hook:
 adrp x9,scratch
 add x9,x9,:lo12:scratch
 ldp x10,x12,[x9,#72]
 ldr x13,[x19,#32]
 cmp x10,x13
 b.ne skip
 ldr x13,[x20,#16]
 ldr x13,[x13,#8]
 add x13,x13,#0x7f,lsl #12
 ldr x14,[x9,#64]
 cmp x13,x14
 b.eq skip
 ldr x14,[x13,#0x5d0]
 cbz x14,skip
 ldr x14,[x14,#416]
 cmp x14,x12
 b.ne skip
 add x14,x13,#0x5c0
 ldr w15,[x14]
 mov w16,#0x5150
 movk w16,#0x3553,lsl #16
 cmp w15,w16
 b.ne once
 add x15,x13,#0x558
 ldp x15,x16,[x15]
 ldp x10,x12,[x12,#64]
 cmp x10,x15
 ccmp x12,x16,#0,eq
 b.ne skip
 ldur d0,[x14,#4]
 ldr s2,[x14,#12]
 fcvtl v0.2d,v0.2s
 fcvt d2,s2
 stur q0,[x28,#40]
 str d2,[x28,#56]
 str q0,[x28,#80]
 str d2,[x28,#96]
 add x14,x28,#0xdf0
 str q0,[x14]
 b loaded
once:
 str x13,[x9,#64]
skip:
 ldp d0,d1,[x28,#40]
 b body_resume
reload_hook:
 adrp x9,reset
 str xzr,[x9,:lo12:reset]
 br x8

.section .hud,"ax"
resolve:
 stp x21,x22,[sp,#-32]!
 stp x23,x30,[sp,#16]
 adr x21,resolve
 adr x22,lookups
 adr x23,after
1:
 ldp w8,w9,[x22],#8
 add x1,x21,x8
 str x0,[x21,x9]
 mov x0,x20
 blr x19
 cmp x22,x23
 b.ne 1b
 ldp x23,x30,[sp,#16]
 ldp x21,x22,[sp],#32
 b resume_lookup
lookups:
.include "table.S"
after:
save_begin:
 adrp x9,scratch
 add x9,x9,:lo12:scratch
 str x19,[x9,#8]
 b save
save_done:
 strb w8,[x21,#0x6c2]
 adrp x10,scratch
 add x10,x10,:lo12:scratch
 ldr x11,[x10,#8]
 cmp x11,x19
 b.ne 1f
 str xzr,[x10,#8]
 ldr x11,[x20]
 ldr x11,[x11,#16]
 cbz x11,1f
 ldr w11,[x11]
 cmp w11,#2
 b.ne 1f
 mov w11,#110
 str w11,[x10,#96]
1:
 b done_return
loaded:
 str d2,[x14,#16]
 mov w10,#180
 movk w10,#1,lsl #16
 str w10,[x9,#96]
 b once
frame:
 adrp x9,scratch
 add x9,x9,:lo12:scratch
 ldrh w10,[x9,#96]
 cbz w10,finish
 sub w10,w10,#1
 strh w10,[x9,#96]
 stp x21,x22,[sp,#-32]!
 stp x23,x30,[sp,#16]
 mov x21,x0
 ldrh w10,[x9,#98]
 adr x22,saved
 adr x23,restored
 cmp w10,#0
 csel x22,x22,x23,eq
 adrp x23,nvn
rect:
 ldrb w1,[x22],#1
 cbz w1,render_end
 ldrb w2,[x22],#1
 ldrb w3,[x22],#1
 ldrb w4,[x22],#1
 mov x0,x21
 ldr x8,[x23,#0x3b0]
 blr x8
 mov x0,x21
 mov w1,wzr
 ldrb w2,[x22],#1
 adr x8,palette
 add x2,x8,x2,lsl #4
 mov w3,#15
 ldr x8,[x23,#0x1718]
 blr x8
 b rect
render_end:
 mov x0,x21
 ldp x23,x30,[sp,#16]
 ldp x21,x22,[sp],#32
finish:
 ldr x8,[x22,#0x860]
 br x8
.balign 16
palette:
 .float 0.008,0.025,0.05,1.0
 .float 0.12,1.0,0.55,1.0
 .float 0.12,0.75,1.0,1.0
 .float 1.0,1.0,1.0,1.0
saved:
 .byte 32,48,186,52,0
 .byte 32,48,4,52,1
 .byte 46,72,5,5,1
 .byte 49,69,5,5,1
 .byte 52,66,5,5,1
 .byte 55,69,5,5,1
 .byte 58,72,5,5,1
 .byte 61,75,5,5,1
 .byte 64,78,5,5,1
 .byte 84,84,16,4,3
 .byte 80,76,4,8,3
 .byte 84,72,12,4,3
 .byte 96,64,4,8,3
 .byte 80,60,16,4,3
 .byte 108,84,12,4,3
 .byte 104,60,4,24,3
 .byte 120,60,4,24,3
 .byte 108,72,12,4,3
 .byte 128,68,4,20,3
 .byte 144,68,4,20,3
 .byte 132,64,4,4,3
 .byte 140,64,4,4,3
 .byte 136,60,4,4,3
 .byte 152,60,4,28,3
 .byte 156,84,16,4,3
 .byte 156,72,12,4,3
 .byte 156,60,16,4,3
 .byte 176,60,4,28,3
 .byte 180,84,12,4,3
 .byte 192,64,4,20,3
 .byte 180,60,12,4,3
 .byte 0
restored:
 .byte 32,48,210,52,0
 .byte 32,48,4,52,2
 .byte 46,72,5,5,2
 .byte 49,69,5,5,2
 .byte 52,66,5,5,2
 .byte 55,69,5,5,2
 .byte 58,72,5,5,2
 .byte 61,75,5,5,2
 .byte 64,78,5,5,2
 .byte 80,60,4,28,3
 .byte 84,60,16,4,3
 .byte 108,84,12,4,3
 .byte 104,64,4,20,3
 .byte 120,64,4,20,3
 .byte 108,60,12,4,3
 .byte 132,84,12,4,3
 .byte 128,60,4,24,3
 .byte 144,60,4,24,3
 .byte 132,72,12,4,3
 .byte 152,60,4,28,3
 .byte 156,84,12,4,3
 .byte 168,64,4,20,3
 .byte 156,60,12,4,3
 .byte 176,60,4,28,3
 .byte 180,84,16,4,3
 .byte 180,72,12,4,3
 .byte 180,60,16,4,3
 .byte 200,60,4,28,3
 .byte 204,84,12,4,3
 .byte 216,64,4,20,3
 .byte 204,60,12,4,3
 .byte 0
