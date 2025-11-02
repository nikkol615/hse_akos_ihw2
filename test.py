import scipy.integrate

test_cases = [
        {'id': 1, 'desc': "Базовый случай [1, 2]", 'a': 0.0, 'b': 1.0, 'start': 1, 'end': 2, 'expected': 6.2},
        {'id': 2, 'desc': "Отрицательный диапазон [-2, -1]", 'a': 0.0, 'b': 1.0, 'start': -2, 'end': -1, 'expected': 6.2},
        {'id': 3, 'desc': "Симметричный диапазон [-2, 2]", 'a': 0.0, 'b': 1.0, 'start': -2, 'end': 2, 'expected': 12.8},
        {'id': 4, 'desc': "Проверка коэффициента 'a'", 'a': 10.0, 'b': 1.0, 'start': 0, 'end': 2, 'expected': 26.4},
        {'id': 5, 'desc': "Проверка коэффициента 'b'", 'a': 0.0, 'b': 10.0, 'start': 0, 'end': 2, 'expected': 64.0},
        {'id': 6, 'desc': "Нулевой диапазон [3, 3]", 'a': 5.0, 'b': 5.0, 'start': 3, 'end': 3, 'expected': 0.0},
        {'id': 7, 'desc': "Обратный диапазон [5, 1]", 'a': 1.0, 'b': 1.0, 'start': 5, 'end': 1, 'expected': -312.4},
        {'id': 8, 'desc': "Проверка на адекватность (b=0)", 'a': 10.0, 'b': 0.0, 'start': 2, 'end': 7, 'expected': 50.0},
        {'id': 9, 'desc': "Большой диапазон [0, 10]", 'a': 0.0, 'b': 1.0, 'start': 0, 'end': 10, 'expected': 20000.0},
        {'id': 10, 'desc': "Отрицательный 'b'", 'a': 100.0, 'b': -1.0, 'start': 0, 'end': 3, 'expected': 251.4}
    ]


def integrand(x, a, b):
    return a + b * x**4

def calculate_integral_python(a, b, start, end):
    result, error = scipy.integrate.quad(integrand, start, end, args=(a, b))
    return result

def run_tests():
    print("--- Запуск автоматизированного тестирования на Python ---")
    
    for case in test_cases:
        actual_result = calculate_integral_python(case['a'], case['b'], case['start'], case['end'])
        
        print(f"Тест #{case['id']}: {case['desc']:<30} -> {actual_result:.14f}")
            
    print("-" * 55)
    

if __name__ == "__main__":
    run_tests()