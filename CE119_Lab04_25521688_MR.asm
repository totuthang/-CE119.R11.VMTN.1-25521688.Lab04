# ==============================================================================
# File    : CE119_Lab04_25521688_MR.asm
# Sinhvien: To Tu Thang - MSSV: 25521688 (d = 8, N = 25521688)
# Mo ta   : Phan Mo rong - Chia co dau (div_sw) va doi so co dau sang chuoi (itoa)
#           Doi chieu div_sw voi lenh div tren Bang 16 va kiem thu itoa(-2147483648)
# ==============================================================================

.data
# 5 cap kiem thu chia co dau theo Bang 16
sdiv_pairs:
    .word 7,          2
    .word -7,         2
    .word 7,          -2
    .word -7,         -2
    .word 0x80000000, -1
sdiv_count:
    .word 5

# Cac gia tri kiem thu itoa (gom gia tri bien -2147483648 va MSSV)
itoa_vals:
    .word 0, 7, -7, 25521688, -25521688, 0x7FFFFFFF, 0x80000000
itoa_count:
    .word 7

str_hdr_div: .asciiz "--- div_sw vs div (thuong, so du) ---\n"
str_hdr_it:  .asciiz "--- itoa / syscall 1 ---\n"
str_comma:   .asciiz ", "
str_pipe:    .asciiz "  |  "
str_sep:     .asciiz " / "
buf:         .space 16          # vung dem >= 12 byte cho chuoi co dau

.text
.globl main

# ------------------------------------------------------------------------------
# main: kiem thu div_sw doi chieu voi div (Bang 16) va kiem thu itoa
# Thanh ghi su dung: $s0 (con tro), $s1 (dem), $s2 (A), $s3 (B), $s4, $s5
# ------------------------------------------------------------------------------
main:
    la    $a0, str_hdr_div
    li    $v0, 4
    syscall

    la    $s0, sdiv_pairs
    lw    $s1, sdiv_count

sdiv_loop:
    beq   $s1, $zero, itoa_start
    lw    $s2, 0($s0)           # $s2 = A
    lw    $s3, 4($s0)           # $s3 = B

    # 1. Chia co dau phan mem: div_sw
    move  $a0, $s2
    move  $a1, $s3
    jal   div_sw                # $v0 = thuong, $v1 = so du
    move  $s4, $v0
    move  $s5, $v1

    move  $a0, $s4              # in thuong div_sw (he 10)
    li    $v0, 1
    syscall
    la    $a0, str_comma
    li    $v0, 4
    syscall
    move  $a0, $s5              # in so du div_sw (he 10)
    li    $v0, 1
    syscall

    la    $a0, str_pipe
    li    $v0, 4
    syscall

    # 2. Chia co dau phan cung: div 2 toan hang
    div   $s2, $s3
    mflo  $s4
    mfhi  $s5

    move  $a0, $s4              # in thuong div (he 10)
    li    $v0, 1
    syscall
    la    $a0, str_comma
    li    $v0, 4
    syscall
    move  $a0, $s5              # in so du div (he 10)
    li    $v0, 1
    syscall

    li    $a0, 10
    li    $v0, 11
    syscall

    addiu $s0, $s0, 8
    addiu $s1, $s1, -1
    j     sdiv_loop

itoa_start:
    la    $a0, str_hdr_it
    li    $v0, 4
    syscall

    la    $s0, itoa_vals
    lw    $s1, itoa_count

itoa_loop:
    beq   $s1, $zero, main_done
    lw    $s2, 0($s0)

    move  $a0, $s2
    la    $a1, buf
    jal   itoa

    la    $a0, buf              # in chuoi do itoa tao
    li    $v0, 4
    syscall
    la    $a0, str_sep
    li    $v0, 4
    syscall
    move  $a0, $s2              # in lai bang syscall 1 (co dau) de doi chieu
    li    $v0, 1
    syscall
    li    $a0, 10
    li    $v0, 11
    syscall

    addiu $s0, $s0, 4
    addiu $s1, $s1, -1
    j     itoa_loop

main_done:
    li    $v0, 10
    syscall

# ------------------------------------------------------------------------------
# div_sw: chia co dau 32 bit theo quy tac trong slide (tach dau, goi divu_sw)
# Tham so  : $a0 = so bi chia (co dau), $a1 = so chia (co dau)
# Tra ve   : $v0 = thuong co dau, $v1 = so du (cung dau voi so bi chia)
#            Neu so chia == 0: $v0 = 0xFFFFFFFF, $v1 = $a0
# Thanh ghi: khung 12 byte luu $ra, $s0 (so bi chia goc), $s1 (so chia goc)
# ------------------------------------------------------------------------------
div_sw:
    bne   $a1, $zero, ds_nz
    li    $v0, -1
    move  $v1, $a0
    jr    $ra

ds_nz:
    addiu $sp, $sp, -12
    sw    $ra, 8($sp)
    sw    $s0, 4($sp)
    sw    $s1, 0($sp)

    move  $s0, $a0              # luu so bi chia goc
    move  $s1, $a1              # luu so chia goc
    bgez  $a0, ds_chk_b
    subu  $a0, $zero, $a0       # |a| (subu xu ly an toan 0x80000000)

ds_chk_b:
    bgez  $a1, ds_call
    subu  $a1, $zero, $a1       # |b|

ds_call:
    jal   divu_sw               # chia hai tri tuyet doi

    xor   $t0, $s0, $s1         # neu a va b trai dau -> doi dau thuong
    bgez  $t0, ds_rem
    subu  $v0, $zero, $v0

ds_rem:
    bgez  $s0, ds_done          # so du cung dau voi so bi chia goc
    subu  $v1, $zero, $v1

ds_done:
    lw    $s1, 0($sp)
    lw    $s0, 4($sp)
    lw    $ra, 8($sp)
    addiu $sp, $sp, 12
    jr    $ra

# ------------------------------------------------------------------------------
# itoa: doi so nguyen co dau 32 bit sang chuoi thap phan (goi utoa)
# Tham so  : $a0 = gia tri co dau, $a1 = dia chi vung dem (>= 12 byte)
# Tra ve   : $v0 = do dai chuoi (tinh ca dau '-' neu am); ket thuc bang byte 0
# Thanh ghi: khung 8 byte luu $ra, $s0 (co dau am: 0 hoac 1)
# ------------------------------------------------------------------------------
itoa:
    addiu $sp, $sp, -8
    sw    $ra, 4($sp)
    sw    $s0, 0($sp)

    move  $s0, $zero            # mac dinh khong am
    bgez  $a0, it_call
    li    $t0, 45               # ky tu '-'
    sb    $t0, 0($a1)
    addiu $a1, $a1, 1           # dich con tro vung dem sang phai 1 byte
    subu  $a0, $zero, $a0       # -(-2^31) = 0x80000000, dung khi coi khong dau
    li    $s0, 1

it_call:
    jal   utoa                  # chuyen phan tri tuyet doi sang chuoi
    addu  $v0, $v0, $s0         # cong them 1 neu co dau '-'

    lw    $s0, 0($sp)
    lw    $ra, 4($sp)
    addiu $sp, $sp, 8
    jr    $ra

# ------------------------------------------------------------------------------
# divu_sw: chia khong dau 32 bit theo giai thuat 64 bit trong slide (33 buoc)
# Tham so  : $a0 = so bi chia, $a1 = so chia ; Tra ve: $v0 = thuong, $v1 = so du
# Thanh ghi: $t0-$t5; thu tuc la, khong dung div/divu
# ------------------------------------------------------------------------------
divu_sw:
    bne   $a1, $zero, du_start
    li    $v0, -1
    move  $v1, $a0
    jr    $ra
du_start:
    move  $t0, $a0
    move  $t1, $zero
    move  $t2, $zero
    move  $t3, $a1
    move  $v0, $zero
    li    $t4, 33
du_loop:
    sll   $v0, $v0, 1
    sltu  $t5, $t1, $t3
    bne   $t5, $zero, du_next
    bne   $t1, $t3, du_sub
    sltu  $t5, $t0, $t2
    bne   $t5, $zero, du_next
du_sub:
    sltu  $t5, $t0, $t2
    subu  $t0, $t0, $t2
    subu  $t1, $t1, $t3
    subu  $t1, $t1, $t5
    ori   $v0, $v0, 1
du_next:
    sll   $t5, $t3, 31
    srl   $t2, $t2, 1
    or    $t2, $t2, $t5
    srl   $t3, $t3, 1
    addiu $t4, $t4, -1
    bne   $t4, $zero, du_loop
    move  $v1, $t0
    jr    $ra

# ------------------------------------------------------------------------------
# rev_range: dao nguoc doan ky tu [l..r] tai cho (tai su dung tu LAB 03)
# Tham so  : $a0 = dia chi chuoi, $a1 = l, $a2 = r ; Thanh ghi: $t0-$t4
# ------------------------------------------------------------------------------
rev_range:
    slt   $t0, $a1, $a2
    beq   $t0, $zero, rr_done
    addu  $t1, $a0, $a1
    addu  $t2, $a0, $a2
    lbu   $t3, 0($t1)
    lbu   $t4, 0($t2)
    sb    $t4, 0($t1)
    sb    $t3, 0($t2)
    addiu $a1, $a1, 1
    addiu $a2, $a2, -1
    j     rev_range
rr_done:
    jr    $ra

# ------------------------------------------------------------------------------
# utoa: doi so 32 bit khong dau sang chuoi thap phan (goi divu_sw, rev_range)
# Tham so  : $a0 = gia tri, $a1 = vung dem (>= 11 byte) ; Tra ve: $v0 = so chu so
# Thanh ghi: khung 16 byte luu $ra, $s0, $s1, $s2
# ------------------------------------------------------------------------------
utoa:
    addiu $sp, $sp, -16
    sw    $ra, 12($sp)
    sw    $s0, 8($sp)
    sw    $s1, 4($sp)
    sw    $s2, 0($sp)
    move  $s0, $a0
    move  $s1, $a1
    move  $s2, $zero
ut_loop:
    move  $a0, $s0
    li    $a1, 10
    jal   divu_sw
    move  $s0, $v0
    addiu $t0, $v1, 48
    addu  $t1, $s1, $s2
    sb    $t0, 0($t1)
    addiu $s2, $s2, 1
    bne   $s0, $zero, ut_loop
    addu  $t1, $s1, $s2
    sb    $zero, 0($t1)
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

# ------------------------------------------------------------------------------
# print_pair (cap san): in $a0 va $a1 dang hex, cach nhau dau cach, roi xuong dong
#   vao: $a0, $a1 ; dung: $t9, $v0 ; khong goi thu tuc khac
# ------------------------------------------------------------------------------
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
