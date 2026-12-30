.section .text.start, "ax", @progbits
.globl _start
_start:
    .option push
    .option norelax
    la gp, __global_pointer$
    .option pop
    la sp, __stack_top
    la t0, __bss_start
    la t1, __bss_end
1:
    bgeu t0, t1, 2f
    sd zero, 0(t0)
    addi t0, t0, 8
    j 1b
2:
    call main
    // QEMU virt test finisher. Report a nonzero process status on failure.
    li t0, 0x100000
    li t1, 0x5555
    beqz a0, 3f
    li t1, 0x13333
3:
    fence iorw, iorw
    sw t1, 0(t0)
4:
    j 4b
