random_number = randint(1, 10)

while True:
    answer = input("Вгадай число від 1 до 10:")
    try:
        answer = int(answer)
        if answer < 1 or answer > 10:
            print("Число має бути від 1 до 10.")
        elif answer != random_number:
            print("Спробуй ще раз")
        else:
            print("Вітаю! Ви вгадали!")
            break
    except:
        print("Помилка! Введіть число.")
