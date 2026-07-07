.section .data
SIZE:   .word 128
A:      .space 65536          
B:      .space 65536
C:      .space 65536

    .section .bss
    .align 12
stack:
    .space 8192
stack_top:

    .section .text
    .globl _start
_start:
    la      sp, stack_top      
    j       main

main:
    li      x28, 0              
    li      x8, 128             
    la      x5, A               
    la      x6, B               
    la      x7, C              

i_loop:
    bge     x28, x8, finish     
    li      x29, 0              

j_loop:
    bge     x29, x8, next_i     

    li      x30, 0              
    fmv.s.x f0, x0              

k_loop:
    bge     x30, x8, store_result  

    # A[i][k] - f1
    mul     x9, x28, x8        
    add     x9, x9, x30         
    slli    x9, x9, 2           
    add     x9, x9, x5          
    flw     f1, 0(x9)

    # B[k][j] - f2
    mul     x11, x30, x8        
    add     x11, x11, x29       
    slli    x11, x11, 2         
    add     x11, x11, x6       
    flw     f2, 0(x11)

    fmadd.s f0, f1, f2, f0      

    addi    x30, x30, 1
    j       k_loop

store_result:
    # C[i][j] - f0
    mul     x15, x28, x8        
    add     x15, x15, x29       
    slli    x15, x15, 2         
    add     x15, x15, x7        
    fsw     f0, 0(x15)

    addi    x29, x29, 1         
    j       j_loop

next_i:
    addi    x28, x28, 1         
    j       i_loop

finish:
    li      a7, 93              
    li      a0, 0
    ecall