.data
val: .word 5
.text
.globl main
main:
la x1, val
li x5, 100
loop_mem:
lw x3, 0(x1)
addi x3, x3, 1
sw x3, 0(x1)
addi x5, x5, -1
bnez x5, loop_mem
end:
li a7, 10
ecall