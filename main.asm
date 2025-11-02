.data
prompt_a:     .asciz "Enter coefficient a (double): "
prompt_b:     .asciz "Enter coefficient b (double): "
prompt_start: .asciz "Enter integration start (integer): "
prompt_end:   .asciz "Enter integration end (integer): "
result_msg:   .asciz "Integration result: "
h:            .double 0.0001

.text

# =============================================================================
#                       MACROS
# =============================================================================
.macro print_string (%label)
    la a0, %label
    li a7, 4        # Системный вызов для печати строки
    ecall
.end_macro

.macro read_double (%dest_reg)
    li a7, 7        # Системный вызов для чтения числа double
    ecall
    fmv.d %dest_reg, fa0
.end_macro

.macro print_double (%src_reg)
    fmv.d fa0, %src_reg
    li a7, 3        # Системный вызов для печати числа double
    ecall
.end_macro

.macro read_int (%dest_reg)
    li a7, 5        # Системный вызов для чтения целого числа
    ecall
    mv %dest_reg, a0
.end_macro

.macro calculate_integral (%result_reg, %a_reg, %b_reg, %start_reg, %end_reg)
    # Передача фактических параметров в подпрограмму integrate:
    fmv.d fa0, %a_reg      # fa0 (a) = %a_reg (коэффициент a)
    fmv.d fa1, %b_reg      # fa1 (b) = %b_reg (коэффициент b)
    mv    a0, %start_reg   # a0 (start) = %start_reg (начало отрезка)
    mv    a1, %end_reg     # a1 (end) = %end_reg (конец отрезка)
    jal ra, integrate      # Вызов функции интегрирования
    # Перенос возвращаемого результата:
    fmv.d %result_reg, fa0 # %result_reg = fa0 (результат интеграла)
.end_macro

# =============================================================================
#                       MAIN FUNCTION
# =============================================================================
.globl main

main:
    print_string(prompt_a)      # Запрос ввода коэффициента a
    read_double(fs0)            # Чтение a
    print_string(prompt_b)      # Запрос ввода коэффициента b
    read_double(fs1)            # Чтение b
    print_string(prompt_start)  # Запрос ввода начала отрезка
    read_int(s0)                # Чтение начала отрезка
    print_string(prompt_end)    # Запрос ввода конца отрезка
    read_int(s1)                # Чтение конца отрезка
    calculate_integral(fs4, fs0, fs1, s0, s1) # Вычисление интеграла
    print_string(result_msg)    # Вывод сообщения о результате
    print_double(fs4)           # Печать результата
    li a7, 10                   # Системный вызов для завершения программы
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