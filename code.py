# Продовжи писати програму
trainings = {
    "Онбордінг":{
        "відповідальний": "Григоров О. С.",
        "теми": ["техніка безпеки", "робота в команді"],
        "дата": "15.05"
    },
    "Підвищення кваліфікації":{
        "відповідальний": "Череватий К. І.",
        "теми": ["лідерство", "комп. грамотність"],
        "дата": "20.11"
    }
}

print("Тренінги ProTeam")
print("1-назви тренінгів, 2-інфо про тренінг")
answer = input("Номер дії, (off-вийти)")
while answer != "off":
    if answer == "1":
        for key in trainings.keys():
            print("-", key)
    if answer == "2":
        tr = input("Назва тренінга:")
        if tr in trainings:
            for value in trainings[tr].values():
                print(value)
        else:
           print('Такого тренінгу не існує!')
    answer = input("Номер дії, (off-вийти)")
