.data
pairs:
    .word 0x7FFFFFFF, 0x00000001
    .word 0xFFFFFFFF, 0x00000001
    .word 0x80000000, 0x80000000
    .word 0x00000001, 0x00000002
    .word 0x5A5A5A5A, 0xA5A5A5A6
pair_count:
    .word 5

.text
.globl main
main:
    la    $s0, pairs            # $s0 = dia chi cap dau tien
    lw    $s1, pair_count       # $s1 = so cap can kiem thu (5)

main_loop:
    beq   $s1, $zero, main_done
    lw    $a0, 0($s0)           # $a0 = A
    lw    $a1, 4($s0)           # $a1 = B
    jal   add_flags             # $v0 = tong 32 bit, $v1 = C + 2*V

    move  $a0, $v0              # truyen tong vao $a0
    move  $a1, $v1              # truyen ma co vao $a1
    jal   print_pair            # in dang hex: tong ma_co

    addiu $s0, $s0, 8           # chuyen sang cap tiep theo (2 word = 8 byte)
    addiu $s1, $s1, -1          # giam bien dem
    j     main_loop

main_done:
    li    $v0, 10             
    syscall
add_flags:
    addu  $v0, $a0, $a1         # tong 32 bit khong gay ngoai le tran
    sltu  $t0, $v0, $a0         # C = 1 neu tong khong dau < A (co nho c32)
    xor   $t1, $a0, $v0         # bit 31 = 1 khi dau A khac dau tong
    xor   $t2, $a1, $v0         # bit 31 = 1 khi dau B khac dau tong
    and   $t1, $t1, $t2         # bit 31 = 1 khi A, B cung dau va khac dau tong
    srl   $t1, $t1, 31          # dua V ve bit 0
    sll   $t1, $t1, 1           # dich trai 1 bit thanh 2*V
    or    $v1, $t0, $t1         # ghep thanh $v1 = C + 2*V
    jr    $ra
print_pair:
    move  $t9, $a1
    li    $v0, 34               # in so nguyen dang hex
    syscall
    li    $a0, 32               # dau cach
    li    $v0, 11
    syscall
    move  $a0, $t9
    li    $v0, 34
    syscall
    li    $a0, 10               # xuong dong
    li    $v0, 11
    syscall
    jr    $ra
