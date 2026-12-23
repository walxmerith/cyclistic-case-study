# Cyclistic. Чем обычные пользователи отличаются от подписчиков сервиса?

*[The English version is located below](#cyclistic-how-do-casual-riders-differ-from-members)*

Это учебный проект: итоговая работа (capstone) курса Google Data Analytics.

**Статус:** проект завершён, пройдены все шесть этапов курса.

## Задача

Cyclistic — это вымышленный сервис проката велосипедов в Чикаго. Директор по маркетингу хочет перевести обычных пользователей (тех, кто пользуется разовыми поездками и дневными абонементами) в постоянных подписчиков. Чтобы спланировать рекламную кампанию, необходимо понять, чем обычные пользователи отличаются от подписчиков сервиса в использовании велосипедов за последние 12 месяцев: когда катаются, как долго катаются, на чём катаются, где, и какая доля поездок обычных пользователей похожа на поездки подписчиков сервиса на работу.

Более подробная постановка задачи, метрики, гипотезы и ограничения: [docs/01_ask.md](docs/01_ask.md).

## Презентация

[![Обложка презентации](images/presentation_cover.jpg)](presentation/cyclistic_presentation.pdf)

[Открыть презентацию в PDF, 20 слайдов](presentation/cyclistic_presentation.pdf)

Каждая пятая поездка обычного пользователя похожа на дорогу на работу, за год таких поездок набирается 438 тысяч. Если кататься так регулярно, подписка окупится за 46 поездок в год. Поэтому я предлагаю начать рекламную кампанию с этих пользователей: запустить её в апреле, показывать предложение в приложении и сначала сравнить результат на двух случайных группах.

![Шесть слайдов из презентации](images/presentation_slides.png)

## Данные

Данные о поездках опубликовала [Divvy](https://divvybikes.com/system-data), городская система велопроката и микромобильности в Чикаго. Было взято 12 месячных файлов за период с ноября 2025 года по октябрь 2026 года, всего около 6,3 миллиона строк. Сами CSV-файлы в репозиторий не входят.

## Использованные инструменты

| Инструмент | Для чего использовался |
|---|---|
| SQL (ClickHouse) | загрузка, очистка и все расчёты по 6 миллионам поездок |
| Python (pandas, Matplotlib, SciPy) | сверка результатов с SQL, проверка статистической значимости, графики |
| Google Sheets, Excel | калькулятор окупаемости подписки |
| Power BI | дашборд |

## Что было сделано

### 1. Постановка задачи

Сформулировал бизнес-задачу, выбрал метрики и записал три гипотезы, чтобы затем проверить их на данных.

Файл: [docs/01_ask.md](docs/01_ask.md)

### 2. Подготовка данных

Сначала провёл первичный анализ данных: посчитал строки в каждом файле и посмотрел, как поездки распределены по месяцам. Больше всего поездок было в июле, меньше всего в январе, разница в 6,3 раза.

Затем проверил типы столбцов, категории и повторы. Выяснилось, что часть файлов разбита по дате начала поездки, а часть по дате окончания. Из-за этого 35 поездок на стыке апреля и мая 2026 года записаны дважды.

После этого загрузил данные в таблицу ClickHouse, и запросы стали выполняться примерно в 48 раз быстрее: 0,14 секунды вместо 6,8.

Файлы: [docs/02_prepare.md](docs/02_prepare.md), [sql/01_explore.sql](sql/01_explore.sql), [sql/02_duplicates.sql](sql/02_duplicates.sql), [sql/03_columns.sql](sql/03_columns.sql), [sql/04_load.sql](sql/04_load.sql)

### 3. Очистка данных

В данных нашлись поездки с отрицательной длительностью (из-за перевода часов), ложные старты короче минуты и велосипеды, которые не возвращали больше суток. Для очистки составил 7 правил. Они убрали 165 282 строки (2,63%), осталось 6 129 169 поездок.

Файлы: [docs/03_process.md](docs/03_process.md), [sql/05_problems.sql](sql/05_problems.sql), [sql/06_clean.sql](sql/06_clean.sql)

### 4. Анализ

Обычные пользователи сильнее зависят от сезона: летом они катаются в 10,7 раза чаще, чем зимой, а подписчики в 3,9 раза. На выходные дни приходится 37,6% поездок обычных пользователей и 23,7% поездок подписчиков.

![Поездки по часам в будние дни](images/weekday_hours.png)

*Описание: поездки по часам в будние дни. У подписчиков (Members) два пика, утренний и вечерний, у обычных пользователей (Casual riders) только вечерний.*

Поездки обычных пользователей длиннее: медиана 11,1 минуты против 8,7 минуты у подписчиков. Результат я сверил в Python и проверил тестом Манна — Уитни. Разница статистически значима, но небольшая: если сравнить две случайные поездки, поездка обычного пользователя окажется длиннее в 59% случаев. Зимой она пропадает: в январе медианы 7,1 и 7,2 минуты.

![Длительность поездок](images/ride_duration.png)

*Описание: длительность поездок. Чаще всего обе группы катаются 4–6 минут, но длинных поездок у обычных пользователей больше.*

Расстояние отличается меньше, чем время: медиана 1,79 км против 1,63. На электровелосипеде обе группы проезжают одинаковые 1,82 км, однако обычный пользователь тратит на них 10,3 минуты, а подписчик 8,3. Получается, что обычные пользователи катаются медленнее.

Самые популярные станции обычных пользователей находятся у озера, пирса и музеев, а самые популярные станции подписчиков в деловом центре. В топ-20 у двух групп совпадают только 6 станций. Самые частые маршруты подписчиков неожиданно оказались в 10 километрах от центра, вокруг Чикагского университета.

При этом 20,3% поездок обычных пользователей похожи на дорогу на работу: будний день, час пик, не дольше 20 минут. Тому, кто регулярно катается так на электровелосипеде, подписка окупится за 46 поездок в год. С апреля по октябрь это примерно полторы поездки в неделю. Расчёт можно посмотреть в [Google Sheets](https://docs.google.com/spreadsheets/d/1FPRLT6TwNDjSO_3SpfiXj70Azfu3HwWpu5DLDOzSKzQ).

Файлы: [docs/04_analyze.md](docs/04_analyze.md), [sql/07_when.sql](sql/07_when.sql), [sql/08_how.sql](sql/08_how.sql), [sql/09_where.sql](sql/09_where.sql), [sql/10_segment.sql](sql/10_segment.sql), [sql/11_economics.sql](sql/11_economics.sql), [sql/14_distance_routes.sql](sql/14_distance_routes.sql), [notebooks/01_duration_and_timing.ipynb](notebooks/01_duration_and_timing.ipynb), [excel/membership_calculator.xlsx](excel/membership_calculator.xlsx)

### 5. Дашборд

Для дашборда собрал в ClickHouse четыре небольшие таблицы, около 16,6 тысячи строк вместо 6 миллионов. На их основе сделал в Power BI две страницы и сверил все числа с SQL.

![Дашборд, страница 1](images/dashboard_overview.png)

*Описание: обычные пользователи катаются более сезонно и чаще, чем подписчики, в выходные дни, их поездки длиннее. У подписчиков 2 будничных пика: в 8:00 и в 17:00. У обычных пользователей только вечерний пик.*

![Дашборд, страница 2](images/dashboard_target.png)

*Описание: как перевести обычных пользователей в статус подписчиков. Каждая пятая их поездка похожа на дорогу на работу, и большинство главных станций для таких поездок находится в деловом центре. Подписка окупается за 30–48 поездок в год.*

Файлы: [powerbi/cyclistic_dashboard.pbix](powerbi/cyclistic_dashboard.pbix), [дашборд в PDF](powerbi/cyclistic_dashboard.pdf), [docs/05_share.md](docs/05_share.md), [sql/12_marts.sql](sql/12_marts.sql)

### 6. Проверка выводов и презентация

Перед презентацией ещё раз проверил свои выводы. Поездки, похожие на дорогу на работу, начинаются по всему городу: на десять самых популярных станций приходится только 7,1% из них. Поэтому предлагать подписку лучше в приложении, а реклама на станциях может быть вторым каналом. Кроме того, 70% таких поездок приходится на вечер, и часть из них может оказаться обычной прогулкой.

Чтобы проверить это, я применил то же правило к выходным дням, когда на работу ездят немногие. У подписчиков таких поездок в выходной день в 2,2 раза меньше, чем в будний, а у обычных пользователей почти столько же: 1 527 против 1 685. Значит, в 438 тысяч попали и короткие прогулки, поэтому людей для пилота необходимо отбирать по числу поездок в месяц, а не по одной поездке.

Файлы: [презентация в PDF](presentation/cyclistic_presentation.pdf), [docs/05_share.md](docs/05_share.md), [sql/13_presentation.sql](sql/13_presentation.sql), [sql/16_final_checks.sql](sql/16_final_checks.sql)

### 7. Рекомендации

Составил три рекомендации для отдела маркетинга:

1. Предлагать подписку в приложении тем, кто катается в будни в час пик.
2. Начать в апреле, пока впереди весь сезон.
3. Сразу после поездки показывать личный расчёт: сколько она стоила и сколько стоила бы с подпиской.

Для каждой записал, на каких числах она основана и что может пойти не так. Подписка экономит деньги клиента, и компания их недополучит, поэтому сначала предлагаю пробный запуск (пилот) на двух случайных группах. В нём необходимо сравнить и продажи подписки, и выручку с клиента. Если пилот сработает, следующими стоит взять тех, кто катается каждые выходные.

Файлы: [docs/06_act.md](docs/06_act.md), [sql/15_act.sql](sql/15_act.sql)

## Что дальше

Данные охватывают 12 месяцев, и по ним не видно, повторяется ли сезон из года в год. Следующим шагом я бы сравнил их с прошлыми годами и погодой: архивы Divvy открыты, а запросы для них почти не придётся менять.

## Как повторить

1. Скачать со страницы [divvybikes.com/system-data](https://divvybikes.com/system-data) 12 архивов, с ноября 2025 года по октябрь 2026 года, и распаковать CSV-файлы в папку `data/raw/`.
2. Установить ClickHouse (в Windows через WSL) и запустить его из папки проекта с постоянной базой: `clickhouse local --path ~/clickhouse/db`.
3. Запустить файлы из папки `sql/` по порядку в одной сессии. Менять в них ничего не нужно, пути указаны от папки проекта. Файлы 01–03 проверяют исходные данные, 04–06 загружают и очищают их, 07–11 и 13–16 считают результаты. Файл 12 сохраняет таблицы для Power BI, его можно пропустить: готовые таблицы лежат в `data/powerbi/`.
4. Для ноутбука установить библиотеки (`pip install -r requirements.txt`), создать папку `data/processed/` и выгрузить в неё очищенную таблицу. Запрос для выгрузки есть в первой ячейке ноутбука.

После очистки должно остаться 6 129 169 поездок.

## Структура репозитория

| Папка | Что внутри |
|---|---|
| `docs/` | описание каждого этапа: задача, данные, очистка, анализ, дашборд и презентация, рекомендации |
| `sql/` | запросы |
| `notebooks/` | ноутбук Jupyter с расчётами на Python |
| `images/` | графики и скриншоты |
| `excel/` | калькулятор окупаемости подписки |
| `powerbi/` | дашборд Power BI, таблицы для него лежат в `data/powerbi/` |
| `presentation/` | презентация в PDF на русском и английском |
| `requirements.txt` | библиотеки Python для ноутбука |

---

# Cyclistic. How do casual riders differ from members?

*[Русская версия находится выше](#cyclistic-чем-обычные-пользователи-отличаются-от-подписчиков-сервиса)*

This is a study project: the capstone of the Google Data Analytics course.

**Status:** the project is finished, all six stages of the course are done.

## Task

Cyclistic is a fictional bike-share company in Chicago. The marketing director wants to turn casual riders (people who buy single rides and day passes) into annual members. To plan the ad campaign, I need to understand how casual riders and members used the bikes differently over the last 12 months: when they ride, for how long, on which bikes, where, and what share of casual rides looks like a member's trip to work.

The full problem statement, metrics, hypotheses and limitations: [docs/01_ask.md](docs/01_ask.md) (in Russian).

## Presentation

[![Presentation cover](images/presentation_cover_en.jpg)](presentation/cyclistic_presentation_en.pdf)

[Open the presentation in PDF, 20 slides](presentation/cyclistic_presentation_en.pdf)

One casual ride in five looks like a trip to work, which adds up to 438 thousand rides a year. For someone who rides like this regularly, the membership pays off after 46 rides a year. That is why I suggest starting the ad campaign with these riders: launch it in April, show the offer in the app and first compare the results in two random groups.

![Six slides from the presentation](images/presentation_slides_en.png)

## Data

The trip data is published by [Divvy](https://divvybikes.com/system-data), the bike-share and micromobility system of Chicago. I took 12 monthly files from November 2025 to October 2026, about 6.3 million rows in total. The CSV files themselves are not included in the repository.

## Tools used

| Tool | What it was used for |
|---|---|
| SQL (ClickHouse) | loading, cleaning and all calculations on 6 million rides |
| Python (pandas, Matplotlib, SciPy) | checking the results against SQL, a significance test, charts |
| Google Sheets, Excel | membership break-even calculator |
| Power BI | dashboard |

## What was done

### 1. Problem statement

I defined the business task, chose the metrics and wrote down three hypotheses to test on the data.

File: [docs/01_ask.md](docs/01_ask.md)

### 2. Data preparation

I started with an initial analysis of the data: counted the rows in every file and looked at how the rides are spread over the months. July has the most rides and January the fewest, a 6.3-fold difference.

Then I checked column types, categories and duplicates. Some files turned out to be split by the date the ride started and others by the date it ended. As a result, 35 rides on the border of April and May 2026 were recorded twice.

After that I loaded the data into a ClickHouse table, and queries became about 48 times faster: 0.14 seconds instead of 6.8.

Files: [docs/02_prepare.md](docs/02_prepare.md), [sql/01_explore.sql](sql/01_explore.sql), [sql/02_duplicates.sql](sql/02_duplicates.sql), [sql/03_columns.sql](sql/03_columns.sql), [sql/04_load.sql](sql/04_load.sql)

### 3. Data cleaning

The data had rides with a negative duration (caused by the clock change), false starts shorter than a minute and bikes that were not returned for more than a day. I wrote 7 cleaning rules. They removed 165,282 rows (2.63%) and left 6,129,169 rides.

Files: [docs/03_process.md](docs/03_process.md), [sql/05_problems.sql](sql/05_problems.sql), [sql/06_clean.sql](sql/06_clean.sql)

### 4. Analysis

Casual riders depend on the season more: they ride 10.7 times more in summer than in winter, while for members the difference is 3.9 times. Weekends account for 37.6% of casual rides and 23.7% of member rides.

![Rides by hour on weekdays](images/weekday_hours.png)

*Description: rides by hour on weekdays. Members have two peaks, in the morning and in the evening. Casual riders have only the evening one.*

Casual rides are longer: the median is 11.1 minutes against 8.7 for members. I checked this result in Python and ran a Mann-Whitney test. The difference is statistically significant but small: if you compare two random rides, the casual one is longer in 59% of cases. It disappears in winter: in January the medians are 7.1 and 7.2 minutes.

![Ride duration](images/ride_duration.png)

*Description: ride duration. Rides of 4–6 minutes are the most common in both groups, but casual riders take more long rides.*

The distance differs less than the time: the median is 1.79 km against 1.63. On an e-bike both groups cover the same 1.82 km, but a casual rider needs 10.3 minutes for it and a member 8.3. So casual riders ride more slowly.

The most popular casual stations are near the lake, the pier and the museums, and the most popular member stations are in the business district. Only 6 stations are in the top 20 of both groups. The most popular member routes were a surprise: they are 10 km away from the center, around the University of Chicago.

At the same time, 20.3% of casual rides look like a trip to work: a weekday, rush hour, no longer than 20 minutes. For someone who regularly rides an e-bike this way, the membership pays off after 46 rides a year. From April to October that is about one and a half rides a week. The calculation is in [Google Sheets](https://docs.google.com/spreadsheets/d/1FPRLT6TwNDjSO_3SpfiXj70Azfu3HwWpu5DLDOzSKzQ).

Files: [docs/04_analyze.md](docs/04_analyze.md), [sql/07_when.sql](sql/07_when.sql), [sql/08_how.sql](sql/08_how.sql), [sql/09_where.sql](sql/09_where.sql), [sql/10_segment.sql](sql/10_segment.sql), [sql/11_economics.sql](sql/11_economics.sql), [sql/14_distance_routes.sql](sql/14_distance_routes.sql), [notebooks/01_duration_and_timing.ipynb](notebooks/01_duration_and_timing.ipynb), [excel/membership_calculator.xlsx](excel/membership_calculator.xlsx)

### 5. Dashboard

For the dashboard I built four small tables in ClickHouse, about 16.6 thousand rows instead of 6 million. Then I made two pages in Power BI and checked every number against SQL.

![Dashboard, page 1](images/dashboard_overview.png)

*Description: casual riders are more seasonal, ride more often at weekends than members, and their rides are longer. Members have 2 weekday peaks, at 8:00 and 17:00. Casual riders have only the evening peak.*

![Dashboard, page 2](images/dashboard_target.png)

*Description: how to turn casual riders into members. One casual ride in five looks like a trip to work, and most of the top stations for such rides are in the business district. The membership pays off after 30–48 rides a year.*

Files: [powerbi/cyclistic_dashboard.pbix](powerbi/cyclistic_dashboard.pbix), [dashboard in PDF](powerbi/cyclistic_dashboard.pdf), [docs/05_share.md](docs/05_share.md), [sql/12_marts.sql](sql/12_marts.sql)

### 6. Checking the conclusions and the presentation

Before the presentation I checked my conclusions once again. Rides that look like a trip to work start all over the city: the ten most popular stations account for only 7.1% of them. So it is better to offer the membership in the app, and ads at stations can be the second channel. Besides, 70% of these rides are in the evening, and some of them may be ordinary leisure rides.

To check this, I applied the same rule to weekends, when few people go to work. Members make 2.2 times fewer such rides on a weekend day than on a weekday, while casual riders make almost as many: 1,527 against 1,685. So the 438 thousand also include short leisure rides, and people for the pilot have to be chosen by the number of rides a month, not by a single ride.

Files: [presentation in PDF](presentation/cyclistic_presentation_en.pdf), [docs/05_share.md](docs/05_share.md), [sql/13_presentation.sql](sql/13_presentation.sql), [sql/16_final_checks.sql](sql/16_final_checks.sql)

### 7. Recommendations

I wrote three recommendations for the marketing department:

1. Offer the membership in the app to people who ride at weekday rush hours.
2. Start in April, with the whole season ahead.
3. Show a personal calculation right after a ride: what it cost and what it would cost with a membership.

For each one I noted the numbers behind it and what can go wrong. The membership saves the customer's money, and the company earns less, so I suggest a test launch (a pilot) with two random groups first. It has to compare both membership sales and revenue per customer. If the pilot works, the next audience is people who ride every weekend.

Files: [docs/06_act.md](docs/06_act.md), [sql/15_act.sql](sql/15_act.sql)

## What is next

The data covers 12 months, so it does not show whether the season repeats from year to year. As a next step I would compare it with previous years and the weather: the Divvy archives are open, and the queries would hardly need any changes.

## How to reproduce

1. Download 12 archives, from November 2025 to October 2026, from [divvybikes.com/system-data](https://divvybikes.com/system-data) and unpack the CSV files into `data/raw/`.
2. Install ClickHouse (on Windows through WSL) and start it from the project folder with a persistent database: `clickhouse local --path ~/clickhouse/db`.
3. Run the files from `sql/` in order in one session. Nothing has to be changed in them, the paths are relative to the project folder. Files 01–03 check the source data, 04–06 load and clean it, 07–11 and 13–16 calculate the results. File 12 saves the tables for Power BI and can be skipped: the tables are already in `data/powerbi/`.
4. For the notebook, install the libraries (`pip install -r requirements.txt`), create the folder `data/processed/` and export the clean table into it. The export query is in the first cell of the notebook.

After cleaning there should be 6,129,169 rides.

## Repository structure

| Folder | What is inside |
|---|---|
| `docs/` | every stage described in Russian: task, data, cleaning, analysis, dashboard and presentation, recommendations |
| `sql/` | queries |
| `notebooks/` | Jupyter notebook with Python calculations |
| `images/` | charts and screenshots |
| `excel/` | membership break-even calculator |
| `powerbi/` | Power BI dashboard, its tables are in `data/powerbi/` |
| `presentation/` | presentation in PDF, in Russian and in English |
| `requirements.txt` | Python libraries for the notebook |
