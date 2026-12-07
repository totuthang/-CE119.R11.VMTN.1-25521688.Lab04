.data
div_pairs:
    .word 100,        7
    .word 0xFFFFFFFF, 10
    .word 7,          10
    .word 25521688,   10
    .word 12345,      0
div_count:
    .word 5
utoa_vals:
    .word 0, 7, 10, 0xFFFFFFFF, 25521688, 1000000008
utoa_count:
    .word 6

str_sep: .asciiz " / "
buf:     .space 16            

.text
.globl main
main:
    la    $s0, div_pairs
    lw    $s1, div_count

div_test_loop:
    beq   $s1, $zero, utoa_test_start
    lw    $s2, 0($s0)           # $s2 = so bi chia A
    lw    $s3, 4($s0)           # $s3 = so chia B
    move  $a0, $s2
    move  $a1, $s3
    jal   divu_sw               # $v0 = thuong, $v1 = so du
    move  $a0, $v0
    move  $a1, $v1
    jal   print_pair
    divu  $s2, $s3
    mflo  $a0
    mfhi  $a1
    jal   print_pair

    addiu $s0, $s0, 8
    addiu $s1, $s1, -1
    j     div_test_loop
utoa_test_start:
    la    $s0, utoa_vals
    lw    $s1, utoa_count
utoa_test_loop:
    beq   $s1, $zero, main_done
    lw    $s2, 0($s0)           # $s2 = gia tri can doi

    move  $a0, $s2
    la    $a1, buf
    jal   utoa                  # ghi chuoi vao buf

    la    $a0, buf              # in chuoi do utoa tao
    li    $v0, 4
    syscall

    la    $a0, str_sep          # in " / "
    li    $v0, 4
    syscall

    move  $a0, $s2              # in lai gia tri bang syscall 36 (khong dau)
    li    $v0, 36
    syscall

    li    $a0, 10               # xuong dong
    li    $v0, 11
    syscall

    addiu $s0, $s0, 4
    addiu $s1, $s1, -1
    j     utoa_test_loop

main_done:
    li    $v0, 10               # thoat chuong trinh
    syscall
divu_sw:
    bne   $a1, $zero, du_start  # kiem tra chia cho 0
    li    $v0, -1               # 0xFFFFFFFF
    move  $v1, $a0              # so du = so bi chia
    jr    $ra

du_start:
    move  $t0, $a0              # so du 64 bit: nua thap = so bi chia
    move  $t1, $zero            # so du 64 bit: nua cao = 0
    move  $t2, $zero            # so chia 64 bit: nua thap = 0
    move  $t3, $a1              # so chia 64 bit: nua cao = so chia
    move  $v0, $zero            # thuong = 0
    li    $t4, 33               # lap dung 33 buoc

du_loop:
    sll   $v0, $v0, 1           # dich trai thuong 1 bit
    sltu  $t5, $t1, $t3         # nua cao: so du < so chia?
    bne   $t5, $zero, du_next
    bne   $t1, $t3, du_sub      # neu nua cao so du > so chia -> tru ngay
    sltu  $t5, $t0, $t2         # nua cao bang nhau -> so sanh nua thap
    bne   $t5, $zero, du_next
du_sub:
    sltu  $t5, $t0, $t2         # co muon tu nua thap khi tinh $t0 - $t2
    subu  $t0, $t0, $t2         # nua thap: so du -= so chia
    subu  $t1, $t1, $t3         # nua cao: so du -= so chia
    subu  $t1, $t1, $t5         # tru them bit muon
    ori   $v0, $v0, 1           # dat bit 0 cua thuong = 1

du_next:
    sll   $t5, $t3, 31          # lay bit 0 cua nua cao dua sang bit 31 nua thap
    srl   $t2, $t2, 1           # dich phai nua thap so chia
    or    $t2, $t2, $t5
    srl   $t3, $t3, 1           # dich phai nua cao so chia
    addiu $t4, $t4, -1          # giam bo dem
    bne   $t4, $zero, du_loop

    move  $v1, $t0              # 32 bit thap cua so du la ket qua
    jr    $ra
rev_range:
    slt   $t0, $a1, $a2         # tiep tuc khi l < r
    beq   $t0, $zero, rr_done
    addu  $t1, $a0, $a1         # dia chi buf[l]
    addu  $t2, $a0, $a2         # dia chi buf[r]
    lbu   $t3, 0($t1)
    lbu   $t4, 0($t2)
    sb    $t4, 0($t1)
    sb    $t3, 0($t2)
    addiu $a1, $a1, 1
    addiu $a2, $a2, -1
    j     rev_range
rr_done:
    jr    $ra
utoa:
    addiu $sp, $sp, -16
    sw    $ra, 12($sp)
    sw    $s0, 8($sp)
    sw    $s1, 4($sp)
    sw    $s2, 0($sp)

    move  $s0, $a0              # gia tri con lai can chia
    move  $s1, $a1              # dia chi vung dem
    move  $s2, $zero            # so chu so da sinh
ut_loop:                        # do-while de gia tri 0 van sinh ra "0"
    move  $a0, $s0
    li    $a1, 10
    jal   divu_sw               # $v0 = thuong, $v1 = chu so hang don vi
    move  $s0, $v0
    addiu $t0, $v1, 48          # doi so du sang ma ASCII ('0' = 48)
    addu  $t1, $s1, $s2
    sb    $t0, 0($t1)
    addiu $s2, $s2, 1
    bne   $s0, $zero, ut_loop

    addu  $t1, $s1, $s2
    sb    $zero, 0($t1)         # ghi byte 0 ket thuc chuoi

    move  $a0, $s1              # dao nguoc mang chu so bang rev_range
    move  $a1, $zero
    addiu $a2, $s2, -1
    jal   rev_range

    move  $v0, $s2              # tra ve so chu so
    lw    $s2, 0($sp)
    lw    $s1, 4($sp)
    lw    $s0, 8($sp)
    lw    $ra, 12($sp)
    addiu $sp, $sp, 16
    jr    $ra
utoa_hw:
    addiu $sp, $sp, -16
    sw    $ra, 12($sp)
    sw    $s0, 8($sp)
    sw    $s1, 4($sp)
    sw    $s2, 0($sp)

    move  $s0, $a0
    move  $s1, $a1
    move  $s2, $zero

uth_loop:
    li    $t2, 10
    divu  $s0, $t2              # chia phan cung dang 2 toan hang (1 lenh co ban)
    mflo  $s0                   # thuong
    mfhi  $t0                   # so du
    addiu $t0, $t0, 48          # '0' + so du
    addu  $t1, $s1, $s2
    sb    $t0, 0($t1)
    addiu $s2, $s2, 1
    bne   $s0, $zero, uth_loop

    addu  $t1, $s1, $s2
    sb    $zero, 0($t1)         # ket thuc chuoi

    move  $a0, $s1
    move  $a1, $zero
    addiu $a2, $s2, -1
    jal   rev_range

    move  $v0, $s2
    lw    $s2, 0($sp)
    lw    $s1, 4($sp)
    lw    $s0, 8($sp)
    lw    $ra, 12($sp)
    addiu $sp, $sp, 16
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
