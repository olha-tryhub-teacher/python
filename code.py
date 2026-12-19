surname = input('Введіть прізвище автора')
if surname in authors:
   print('Біографія:', authors[surname])
else:
   answer = input('Автор не знайдений. Додати?').lower()
   if answer == 'так':
       bio = input('введіть біографію')
       authors[surname] = bio
       print(authors)
   else:
       print('Відповідь отримано')
