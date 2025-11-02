.data
# ------------------ Константы из библиотеки ------------------
h:            .double 0.0001

# ------------------ Тестовые данные ------------------
test_a:      .double 0.0, 0.0, 0.0, 10.0, 0.0, 5.0, 1.0, 10.0, 0.0, 100.0
test_b:      .double 1.0, 1.0, 1.0, 1.0, 10.0, 5.0, 1.0, 0.0, 1.0, -1.0
test_start:  .word   1,  -2,  -2,   0,   0,   3,   5,   2,   0,   0
test_end:    .word   2,  -1,   2,   2,   2,   3,   1,   7,  10,   3
expected:    .double 6.2008, 6.2008, 12.8016, 26.4008, 64.008, 0.0, 0.0, 50.0, 20001.0, 251.399
epsilon:     .double 1.0

# ------------------ Строки для вывода ------------------
descriptions:
    .asciz "Test 1: Basic case [1, 2]...\n"
    .asciz "Test 2: Negative range [-2, -1]...\n"
    .asciz "Test 3: Symmetric range [-2, 2]...\n"
    .asciz "Test 4: Coefficient 'a' shift...\n"
    .asciz "Test 5: Coefficient 'b' scale...\n"
    .asciz "Test 6: Zero-length range [3, 3]...\n"
    .asciz "Test 7: Reversed range [5, 1]...\n"
    .asciz "Test 8: Sanity check (b=0)...\n"
    .asciz "Test 9: Large range [0, 10]...\n"
    .asciz "Test 10: Negative 'b'...\n"
pass_msg:    .asciz " -> PASS\n"
fail_msg:    .asciz " -> FAIL. Expected: "
actual_msg:  .asciz ", Actual: "
newline:     .asciz "\n"

.text
# =============================================================================
#                       МАКРОСЫ
# =============================================================================
.macro print_string_from_reg (%reg)
    mv a0, %reg
    li a7, 4
    ecall
.end_macro

.macro print_double_from_reg (%freg)
    fmv.d fa0, %freg
    li a7, 3
    ecall
.end_macro

# =============================================================================
#                       ГЛАВНАЯ ФУНКЦИЯ (ТЕСТОВЫЙ ДВИЖОК)
# =============================================================================
.globl main

main:
    # Инициализация указателей и счетчиков
    la s0, test_a
    la s1, test_b
    la s2, test_start
    la s3, test_end
    la s4, expected
    la s5, descriptions
    li s6, 0          # i = 0 (счетчик цикла)
    li s7, 10         # Количество тестов

test_loop:
    # Условие выхода из цикла тестов
    bge s6, s7, end_tests
    
    # 1. Печать описания теста
    print_string_from_reg(s5)

    # 2. Загрузка данных для вызова
    fld fa0, 0(s0)
    fld fa1, 0(s1)
    lw  a0, 0(s2)
    lw  a1, 0(s3)

    # 3. Вызов подпрограммы integrate
    jal ra, integrate
    
    # 4. Сравнение результата
    fld ft0, 0(s4)
    fsub.d ft1, fa0, ft0
    fabs.d ft1, ft1
    
    la t0, epsilon
    fld ft2, 0(t0)
    
    flt.d t0, ft1, ft2
    
    # 5. Вывод статуса (PASS/FAIL)
    bnez t0, test_passed

test_failed:
    la a0, fail_msg
    li a7, 4
    ecall
    print_double_from_reg(ft0)
    la a0, actual_msg
    li a7, 4
    ecall
    print_double_from_reg(fa0)
    la a0, newline
    li a7, 4
    ecall
    j next_test

test_passed:
    la a0, pass_msg
    li a7, 4
    ecall

next_test:
    # 6. Перемещение указателей на следующие тестовые данные
    addi s0, s0, 8
    addi s1, s1, 8
    addi s2, s2, 4
    addi s3, s3, 4
    addi s4, s4, 8
    
    mv t0, s5
find_null:
    lb t1, 0(t0)
    beqz t1, null_found
    addi t0, t0, 1
    j find_null
null_found:
    addi s5, t0, 1
    
    addi s6, s6, 1
    j test_loop

end_tests:
    # Завершение программы
    li a7, 10
    ecall

# =============================================================================
#                       SUBPROGRAMS
# =============================================================================

# -----------------------------------------------------------------------------
# Subprogram: calculate_y
# Рассчитывает значение функции y = a + b*x^4
# Вход: fa0 = a, fa1 = b, fa2 = x
# Выход: fa0 = y
# -----------------------------------------------------------------------------
calculate_y:
    fmul.d ft0, fa2, fa2    # ft0 = x^2
    fmul.d ft0, ft0, ft0    # ft0 = x^4
    fmul.d ft1, fa1, ft0    # ft1 = b * x^4
    fadd.d fa0, fa0, ft1    # fa0 = a + b * x^4
    ret                     # Возврат из функции

# -----------------------------------------------------------------------------
# Subprogram: integrate (VERSION 4, REGISTER CONFLICT FIXED)
# -----------------------------------------------------------------------------
integrate:
    # --- Пролог: сохранение регистров в стеке ---
    addi sp, sp, -56        # Выделение места в стеке
    sw   ra, 48(sp)         # Сохранение адреса возврата
    fsd  fs0, 40(sp)        # Сохранение регистров с плавающей точкой
    fsd  fs1, 32(sp)
    fsd  fs2, 24(sp)
    fsd  fs3, 16(sp)
    fsd  fs4, 8(sp)
    fsd  fs5, 0(sp)

    # --- Тело функции ---
    fmv.d fs0, fa0          # fs0 = a
    fmv.d fs1, fa1          # fs1 = b
    la   t0, h              # Загрузка адреса h
    fld  fs4, 0(t0)         # fs4 = h (шаг интегрирования)
    
    fcvt.d.w fa0, a0        # Преобразование начала отрезка (int) в double
    fcvt.d.w fs2, a1        # Преобразование конца отрезка (int) в double
    fmv.d fs5, fa0          # fs5 = текущий x, начинаем с начала отрезка
    fcvt.d.w fs3, zero      # fs3 = сумма интеграла, инициализируем 0
    
    fsub.d fa2, fs2, fa0    # fa2 = end - start
    fdiv.d fa2, fa2, fs4    # fa2 = (end - start) / h, количество шагов
    fcvt.w.d t2, fa2        # Преобразование количества шагов в целое число

integration_loop:
    blez t2, end_integration_loop # Если шаги закончились, выйти из цикла

    fadd.d ft2, fs5, fs4    # ft2 = x + h
    
    # Вычисляем y(x)
    # Передача параметров в calculate_y:
    fmv.d fa0, fs0         # fa0 = a (из fs0)
    fmv.d fa1, fs1         # fa1 = b (из fs1)
    fmv.d fa2, fs5         # fa2 = текущий x (из fs5)
    jal ra, calculate_y    # Вызов calculate_y
    fmv.d ft3, fa0         # ft3 = fa0 (результат y(x))

    # Вычисляем y(x+h)
    # Передача параметров в calculate_y:
    fmv.d fa0, fs0         # fa0 = a (из fs0)
    fmv.d fa1, fs1         # fa1 = b (из fs1)
    fmv.d fa2, ft2         # fa2 = x+h (из ft2)
    jal ra, calculate_y    # Вызов calculate_y
    fmv.d ft4, fa0         # ft4 = fa0 (результат y(x+h))
    
    fle.d t1, ft4, ft3      # Сравниваем y(x+h) и y(x)
    bnez  t1, y_left_is_max # Если y(x) больше, используем его
    fmv.d ft5, ft4          # Иначе используем y(x+h)
    j     add_area
y_left_is_max:
    fmv.d ft5, ft3
add_area:
    fmul.d ft5, ft5, fs4    # Площадь прямоугольника = max(y) * h
    fadd.d fs3, fs3, ft5    # Добавляем площадь к общей сумме

    fadd.d fs5, fs5, fs4    # Переходим к следующему x (x = x + h)
    
    addi t2, t2, -1         # Уменьшаем счетчик шагов
    j integration_loop

end_integration_loop:
    fmv.d fa0, fs3          # Помещаем результат в возвращаемый регистр fa0

    # --- Эпилог: восстановление регистров из стека ---
    fld  fs5, 0(sp)
    fld  fs4, 8(sp)
    fld  fs3, 16(sp)
    fld  fs2, 24(sp)
    fld  fs1, 32(sp)
    fld  fs0, 40(sp)
    lw   ra, 48(sp)         # Восстановление адреса возврата
    addi sp, sp, 56         # Освобождение места в стеке
    ret                     # Возврат из функции
