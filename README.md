# Cyclistic: чем казуальные райдеры отличаются от подписчиков

*English version below.*

Учебный проект: итоговая работа (капстоун) курса Google Data Analytics. **Статус: в работе.**

## Задача
Cyclistic — вымышленный сервис проката велосипедов в Чикаго. Директор по маркетингу хочет перевести казуальных клиентов (разовые поездки и дневные пропуски) в годовые подписчики. Чтобы спланировать кампанию, нужно понять, чем казуалы и подписчики отличаются в использовании велосипедов за последние 12 месяцев: когда катаются, как долго, на чём, где, и какая часть поездок казуалов похожа на поездки подписчиков на работу.

Подробная постановка, метрики, гипотезы и ограничения: [docs/01_ask.md](docs/01_ask.md).

## Данные
Настоящие данные поездок городской системы Divvy: 12 месячных файлов, ноябрь 2025 — октябрь 2026, около 6,3 млн строк. Сами CSV-файлы в репозиторий не входят.

## Инструменты
SQL в ClickHouse (clickhouse local читает CSV напрямую).

## Что сделано
- Поставил задачу, определил метрики и гипотезы: [docs/01_ask.md](docs/01_ask.md).
- Разведка данных: сколько строк в файлах, как поездки распределены по месяцам. Пик в июле, минимум в январе: в январе поездок в 6,3 раза меньше, чем в июле. [sql/01_explore.sql](sql/01_explore.sql).
- Нашёл расхождения в разбивке файлов по месяцам: часть файлов разбита по дате окончания поездки, часть по дате начала.
- Поиск дублей по `ride_id`: 35 повторяющихся номеров поездок, все на стыке файлов за апрель и май 2026. Копии полностью совпадают, при очистке оставлю по одной: [sql/02_duplicates.sql](sql/02_duplicates.sql).
- Проверил типы столбцов и категории: даты прочитались как даты, в типах велосипеда и пользователя нет лишних значений. Подписчики дают 64% поездок, электровелосипеды — 72%. У поездок без станции координаты округлены примерно до 1 км: [sql/03_columns.sql](sql/03_columns.sql).
- Описал источник данных, лицензию и ограничения, проверил данные по ROCCC: [docs/02_prepare.md](docs/02_prepare.md).
- Загрузил данные в таблицу ClickHouse (MergeTree): запросы стали примерно в 48 раз быстрее, чем при чтении CSV (0,14 сек вместо 6,8), данные занимают в 5,6 раза меньше места: [sql/04_load.sql](sql/04_load.sql).

## Что дальше
- Очистка данных с отчётом и журналом изменений.
- Анализ по гипотезам: месяцы, дни недели, часы, длительность, тип велосипеда, станции.
- Визуализации и выводы для маркетинга.

## Структура
- `docs/` — описание задачи и данных
- `sql/` — запросы

---

# Cyclistic: how casual riders differ from members

Google Data Analytics capstone project. **Status: work in progress.**

## Task
Cyclistic is a fictional bike-share company in Chicago. The marketing director wants to convert casual riders (single rides and day passes) into annual members. To plan the campaign, I need to find out how casual riders and members use the bikes differently over the last 12 months: when they ride, for how long, on what, where, and what share of casual rides looks like a member's commute.

Full problem statement, metrics, hypotheses and limitations (in Russian): [docs/01_ask.md](docs/01_ask.md).

## Data
Real trip data from the Divvy city bike system: 12 monthly files, November 2025 to October 2026, about 6.3 million rows. The CSV files are not in the repository.

## Tools
SQL in ClickHouse (clickhouse local reads the CSV files directly).

## Done so far
- Defined the task, metrics and hypotheses: [docs/01_ask.md](docs/01_ask.md).
- Data exploration: row counts per file, rides per month. Peak in July, lowest in January: January has 6.3 times fewer rides than July. [sql/01_explore.sql](sql/01_explore.sql).
- Found inconsistent monthly file splits: some files are split by ride end date, others by start date.
- Duplicate check on `ride_id`: 35 repeated ride IDs, all on the April/May 2026 file boundary. The copies are identical; I will keep one of each during cleaning: [sql/02_duplicates.sql](sql/02_duplicates.sql).
- Checked column types and categories: dates were read as dates, bike and rider types have no stray values. Members make 64% of rides, e-bikes 72%. Rides without a station have coordinates rounded to about 1 km: [sql/03_columns.sql](sql/03_columns.sql).
- Described the data source, license and limitations, checked the data against ROCCC (in Russian): [docs/02_prepare.md](docs/02_prepare.md).
- Loaded the data into a ClickHouse MergeTree table: queries became about 48 times faster than reading the CSV (0.14 sec instead of 6.8), and the data takes 5.6 times less space: [sql/04_load.sql](sql/04_load.sql).

## Next
- Data cleaning with a cleaning report and change log.
- Analysis by hypotheses: months, weekdays, hours, ride length, bike type, stations.
- Visualizations and conclusions for marketing.

## Structure
- `docs/` — problem statement and data description
- `sql/` — queries
