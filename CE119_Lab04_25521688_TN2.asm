.data
pairs:
    .word 0xFFFFFFFF, 0xFFFFFFFF
    .word 0x80000000, 0x80000000
    .word 0x7FFFFFFF, 0x80000000
    .word 25521688,   25521688
    .word -25521688,  25521688
pair_count:
    .word 5

.text
.globl main
main:
    la    $s0, pairs            # $s0 = dia chi mang cap test
    lw    $s1, pair_count       # $s1 = 5

main_loop:
    beq   $s1, $zero, main_done
    lw    $s2, 0($s0)           # $s2 = A
    lw    $s3, 4($s0)           # $s3 = B
    move  $a0, $s2
    move  $a1, $s3
    jal   multu_sw              # $v0 = thap, $v1 = cao
    move  $a0, $v1              # nua cao vao $a0
    move  $a1, $v0              # nua thap vao $a1
    jal   print_pair
    multu $s2, $s3
    mfhi  $a0
    mflo  $a1
    jal   print_pair
    move  $a0, $s2
    move  $a1, $s3
    jal   mult_sw               # $v0 = thap, $v1 = cao
    move  $a0, $v1
    move  $a1, $v0
    jal   print_pair
    mult  $s2, $s3
    mfhi  $a0
    mflo  $a1
    jal   print_pair

    addiu $s0, $s0, 8           # cap tiep theo
    addiu $s1, $s1, -1
    j     main_loop

main_done:
    li    $v0, 10               # thoat chuong trinh
    syscall
multu_sw:
    move  $t0, $a0              # so bi nhan 64 bit: nua thap = $a0
    move  $t1, $zero            # so bi nhan 64 bit: nua cao = 0
    move  $v0, $zero            # tich 64 bit: nua thap = 0
    move  $v1, $zero            # tich 64 bit: nua cao = 0
    li    $t2, 32               # lap dung 32 vong

mu_loop:
    andi  $t3, $a1, 1           # buoc 1: kiem tra bit 0 cua so nhan
    beq   $t3, $zero, mu_shift
    addu  $v0, $v0, $t0         # cong nua thap: tich_lo += so_bi_nhan_lo
    sltu  $t3, $v0, $t0         # tinh bit nho C tu nua thap
    addu  $v1, $v1, $t1         # cong nua cao
    addu  $v1, $v1, $t3         # cong them bit nho C vao nua cao

mu_shift:
    srl   $t3, $t0, 31          # buoc 2: lay bit 31 cua nua thap truoc khi dich
    sll   $t1, $t1, 1           # dich trai nua cao 1 bit
    or    $t1, $t1, $t3         # dua bit 31 nua thap vao bit 0 nua cao
    sll   $t0, $t0, 1           # dich trai nua thap 1 bit
    srl   $a1, $a1, 1           # buoc 3: dich phai logic so nhan 1 bit
    addiu $t2, $t2, -1          # giam bo dem vong
    bne   $t2, $zero, mu_loop
    jr    $ra
mult_sw:
    addiu $sp, $sp, -8          # cap khung ngan xep 8 byte
    sw    $ra, 4($sp)
    sw    $s0, 0($sp)

    xor   $s0, $a0, $a1         # bit 31 cua $s0 = 1 neu A va B trai dau
    bgez  $a0, ms_chk_b
    subu  $a0, $zero, $a0       # |A| (subu khong gay tran voi 0x80000000)

ms_chk_b:
    bgez  $a1, ms_call
    subu  $a1, $zero, $a1       # |B|

ms_call:
    jal   multu_sw              # tinh |A| * |B| -> ($v1:$v0)
    bgez  $s0, ms_done          # cung dau -> giu nguyen tich
    nor   $v0, $v0, $zero       # ~lo
    nor   $v1, $v1, $zero       # ~hi
    addiu $v0, $v0, 1           # (~lo) + 1
    bne   $v0, $zero, ms_done   # chi co nho sang hi khi lo tran ve 0
    addiu $v1, $v1, 1           # cong nho vao hi

ms_done:
    lw    $s0, 0($sp)
    lw    $ra, 4($sp)
    addiu $sp, $sp, 8           # thu hoi khung ngan xep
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
