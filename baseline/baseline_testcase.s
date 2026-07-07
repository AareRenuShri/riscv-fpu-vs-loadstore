.data
fa: .float 5.0
fb: .float 1.0
.text
.globl main
main:
la a0, fa
la a1, fb
flw f1, 0(a0)
flw f2, 0(a1)
fmv.s f3, f1
li t0, 100
loop_fp:
fadd.s f3, f3, f2
addi t0, t0, -1
bnez t0, loop_fp
fsw f3, 0(a0)
done:
li a7, 10
ecall