
# Madbarz

**Факултетен номер:** 2401321028  
**Курс:** Софтуерно моделиране и анализ

## Описание
Курсов проект за платформа за calisthenics и street workout. Потребителите (гост, потребител, модератор, администратор) записват тренировки с упражнения, развиват умения (muscle-up, handstand, front lever, planche), тренират на различни локации и участват в предизвикателства.

Проектът включва релационна база данни в MS SQL Server, Data Warehouse (star schema) и интерактивен BI отчет в Google Looker Studio.

## Файлове
- `01_MadbarzDB.sql` - релационна база данни `MadbarzDB` (9 таблици, 1 процедура, 1 функция, 1 тригер и тестови данни)
- `02_MadbarzDW.sql` - Data Warehouse `MadbarzDW` (3 факт таблици, 6 измерения) и зареждане на данните
- `03_bonus_views.sql` - 2 изгледа (views) за аналитични справки
- `diagrams/` - концептуален модел (Chen), логически модел (Crow's Foot) и DWH модел (UML звезда) във формат `.drawio` и `.png`
- `looker_studio/` (линк към отчета) - визуализации в Google Looker Studio на база експортираните данни от `MadbarzDW`

## Как се пуска
1. Отвори SQL Server Management Studio (SSMS).
2. Изпълни по ред скриптовете `01_MadbarzDB.sql`, `02_MadbarzDW.sql` и `03_bonus_views.sql`.
3. Прегледай диаграмите в папка `diagrams/` и визуализациите в Google Looker Studio.

## Инструменти
draw.io, MS SQL Server, SQL Server Management Studio (SSMS), Google Looker Studio
