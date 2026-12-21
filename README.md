# Cyclistic: чем казуальные райдеры отличаются от подписчиков

*English version below.*

Учебный проект: итоговая работа (капстоун) курса Google Data Analytics. **Статус: финальный этап — дашборд готов, презентация в работе.**

## Задача
Cyclistic — вымышленный сервис проката велосипедов в Чикаго. Директор по маркетингу хочет перевести казуальных клиентов (разовые поездки и дневные пропуски) в годовые подписчики. Чтобы спланировать кампанию, нужно понять, чем казуалы и подписчики отличаются в использовании велосипедов за последние 12 месяцев: когда катаются, как долго, на чём, где, и какая часть поездок казуалов похожа на поездки подписчиков на работу.

Подробная постановка, метрики, гипотезы и ограничения: [docs/01_ask.md](docs/01_ask.md).

## Данные
Настоящие данные поездок городской системы Divvy: 12 месячных файлов, ноябрь 2025 — октябрь 2026, около 6,h3 млн строк. Сами CSV-файлы в репозиторий не входят.

## Инструменты
- **SQL (ClickHouse)** — загрузка, очистка и все расчёты по 6 млн поездок.
- **Python (pandas, matplotlib, SciPy)** — сверка с SQL, распределение длительности, проверка значимости, графики.
- **Google Sheets / Excel** — калькулятор окупаемости подписки.
- **Power BI** — дашборд на витринах данных из ClickHouse.

## Что сделано
- Поставил задачу, определил метрики и гипотезы: [docs/01_ask.md](docs/01_ask.md).
- Разведка данных: сколько строк в файлах, как поездки распределены по месяцам. Пик в июле, минимум в январе: в январе поездок в 6,3 раза меньше, чем в июле. [sql/01_explore.sql](sql/01_explore.sql).
- Нашёл расхождения в разбивке файлов по месяцам: часть файлов разбита по дате окончания поездки, часть по дате начала.
- Поиск дублей по `ride_id`: 35 повторяющихся номеров поездок, все на стыке файлов за апрель и май 2026. Копии полностью совпадают, при очистке оставлю по одной: [sql/02_duplicates.sql](sql/02_duplicates.sql).
- Проверил типы столбцов и категории: даты прочитались как даты, в типах велосипеда и пользователя нет лишних значений. Подписчики дают 64% поездок, электровелосипеды — 72%. У поездок без станции координаты округлены примерно до 1 км: [sql/03_columns.sql](sql/03_columns.sql).
- Описал источник данных, лицензию и ограничения, проверил данные по ROCCC: [docs/02_prepare.md](docs/02_prepare.md).
- Загрузил данные в таблицу ClickHouse (MergeTree): запросы стали примерно в 48 раз быстрее, чем при чтении CSV (0,14 сек вместо 6,8), данные занимают в 5,6 раза меньше места: [sql/04_load.sql](sql/04_load.sql).
- Нашёл и посчитал проблемы в данных до очистки: отрицательная длительность из-за перевода часов, ложные старты короче минуты (только у электровелосипедов), невозвращённые велосипеды с «поездками» дольше суток без координат конца, округлённые координаты у всех поездок без станции: [sql/05_problems.sql](sql/05_problems.sql).
- Очистил данные: 7 правил, убрано 165 282 строки (2,63%), осталось 6 129 169 поездок; добавил длительность, день недели, час и месяц. Журнал очистки и проверки: [docs/03_process.md](docs/03_process.md), запрос: [sql/06_clean.sql](sql/06_clean.sql).
- Анализ, блок 1 — когда катаются: казуалы в 10,8 раза чаще катаются летом, чем зимой (подписчики в 3,9 раза), и делают 37,6% поездок в выходные (подписчики 23,7%). У подписчиков два будничных пика, в 8:00 и 17:00; у казуалов только вечерний: [docs/04_analyze.md](docs/04_analyze.md), [sql/07_when.sql](sql/07_when.sql).
- Анализ, блок 2 — как катаются: медиана поездки казуала 11,1 мин против 8,7 у подписчиков, поездок дольше 30 минут у казуалов в 2,5 раза больше, «по кругу» они катаются в 3,4 раза чаще. Нашёл, что фильтр Divvy для поездок короче минуты сработал только на классических велосипедах: [docs/04_analyze.md](docs/04_analyze.md), [sql/08_how.sql](sql/08_how.sql).
- Анализ на Python: числа совпали с SQL; разница в длительности статистически значима (тест Манна–Уитни), но умеренная — случайная поездка казуала дольше случайной поездки подписчика в 59% пар; разница медиан 2,4 мин (95% ДИ 2,40–2,43, бутстрап): [notebooks/01_duration_and_timing.ipynb](notebooks/01_duration_and_timing.ipynb).
- Анализ, блок 3 — где катаются: казуалы стартуют у озера, пирса и музеев, подписчики — в деловом центре; в топ-20 общих станций только 6. Топ-10 станций казуалов дают 11,5% их поездок, у подписчиков — 6,2%: казуалов проще поймать в немногих точках. Лучшая точка для рекламы — Navy Pier (65,9 тыс. поездок, 76% казуалов): [docs/04_analyze.md](docs/04_analyze.md), [sql/09_where.sql](sql/09_where.sql).
- Анализ, блок 4 — «будущие подписчики»: 20,3% поездок казуалов (438 тыс.) похожи на дорогу на работу — будни, час пик, до 20 минут. Зимой таких поездок 28%: остаются местные. 8 из 10 их стартовых станций — в деловом центре, среди топовых станций подписчиков: [docs/04_analyze.md](docs/04_analyze.md), [sql/10_segment.sql](sql/10_segment.sql).
- Анализ, блок 5 — экономика подписки: калькулятор окупаемости в [Google Sheets](https://docs.google.com/spreadsheets/d/1FPRLT6TwNDjSO_3SpfiXj70Azfu3HwWpu5DLDOzSKzQ) (копия — [excel/membership_calculator.xlsx](excel/membership_calculator.xlsx)). «Рабочему» казуалу на электро подписка окупается за 46 поездок в год (около 1,5 в неделю) и экономит около $800 за сезон: [docs/04_analyze.md](docs/04_analyze.md), [sql/11_economics.sql](sql/11_economics.sql).
- Дашборд, часть 1: собрал в ClickHouse четыре витрины для Power BI (16 тыс. строк вместо 6 млн, суммы сходятся), построил модель «звезда» со справочниками групп и велосипедов: [docs/05_share.md](docs/05_share.md), [sql/12_marts.sql](sql/12_marts.sql).
- Дашборд в Power BI: две страницы — чем казуалы отличаются от подписчиков и кого из них переводить в подписку. Тёмная тема, меры DAX, все числа сверены с SQL: [powerbi/cyclistic_dashboard.pbix](powerbi/cyclistic_dashboard.pbix), [PDF](powerbi/cyclistic_dashboard.pdf), [docs/05_share.md](docs/05_share.md).

![Дашборд Cyclistic: обзор](images/dashboard_overview.png)

*Обзор. Казуалы катаются сезоннее и чаще в выходные, их поездки длиннее. У подписчиков два будничных пика — 8:00 и 17:00, у казуалов только вечерний.*

![Дашборд Cyclistic: кого переводить в подписку](images/dashboard_target.png)

*Кого переводить в подписку. Каждая пятая поездка казуала похожа на дорогу на работу, такие поездки начинаются в деловом центре. Подписка окупается за 30–48 поездок в год.*

![Распределение длительности поездок](images/ride_duration.png)
![Часы поездок в будни](images/weekday_hours.png)

## Что дальше
- Презентация и три рекомендации для маркетинга.

## Структура
- `docs/` — описание задачи, данных, очистки и анализа
- `sql/` — запросы
- `notebooks/` — Jupyter-ноутбуки на Python
- `images/` — графики
- `excel/` — калькулятор окупаемости подписки
- `powerbi/` — дашборд Power BI; витрины для него — в `data/powerbi/`

---

# Cyclistic: how casual riders differ from members

Google Data Analytics capstone project. **Status: final stage — the dashboard is ready, the presentation is in progress.**

## Task
Cyclistic is a fictional bike-share company in Chicago. The marketing director wants to convert casual riders (single rides and day passes) into annual members. To plan the campaign, I need to find out how casual riders and members use the bikes differently over the last 12 months: when they ride, for how long, on what, where, and what share of casual rides looks like a member's commute.

Full problem statement, metrics, hypotheses and limitations (in Russian): [docs/01_ask.md](docs/01_ask.md).

## Data
Real trip data from the Divvy city bike system: 12 monthly files, November 2025 to October 2026, about 6.3 million rows. The CSV files are not in the repository.

## Tools
- **SQL (ClickHouse)** — loading, cleaning and all calculations on 6 million rides.
- **Python (pandas, matplotlib, SciPy)** — cross-check with SQL, ride duration distribution, significance test, charts.
- **Google Sheets / Excel** — membership break-even calculator.
- **Power BI** — dashboard on data marts built in ClickHouse.

## Done so far
- Defined the task, metrics and hypotheses: [docs/01_ask.md](docs/01_ask.md).
- Data exploration: row counts per file, rides per month. Peak in July, lowest in January: January has 6.3 times fewer rides than July. [sql/01_explore.sql](sql/01_explore.sql).
- Found inconsistent monthly file splits: some files are split by ride end date, others by start date.
- Duplicate check on `ride_id`: 35 repeated ride IDs, all on the April/May 2026 file boundary. The copies are identical; I will keep one of each during cleaning: [sql/02_duplicates.sql](sql/02_duplicates.sql).
- Checked column types and categories: dates were read as dates, bike and rider types have no stray values. Members make 64% of rides, e-bikes 72%. Rides without a station have coordinates rounded to about 1 km: [sql/03_columns.sql](sql/03_columns.sql).
- Described the data source, license and limitations, checked the data against ROCCC (in Russian): [docs/02_prepare.md](docs/02_prepare.md).
- Loaded the data into a ClickHouse MergeTree table: queries became about 48 times faster than reading the CSV (0.14 sec instead of 6.8), and the data takes 5.6 times less space: [sql/04_load.sql](sql/04_load.sql).
- Found and counted data problems before cleaning: negative durations caused by the clock change, false starts under one minute (e-bikes only), unreturned bikes with 24-hour-plus "rides" and no end coordinates, rounded coordinates for every ride without a station: [sql/05_problems.sql](sql/05_problems.sql).
- Cleaned the data: 7 rules, 165,282 rows removed (2.63%), 6,129,169 rides left; added ride length, day of week, hour and month. Cleaning log and checks (in Russian): [docs/03_process.md](docs/03_process.md), query: [sql/06_clean.sql](sql/06_clean.sql).
- Analysis, part 1 — when people ride: casual riders ride 10.8 times more in summer than in winter (members 3.9 times) and make 37.6% of their rides at weekends (members 23.7%). Members have two weekday peaks, 8 a.m. and 5 p.m.; casual riders only the evening one: [docs/04_analyze.md](docs/04_analyze.md), [sql/07_when.sql](sql/07_when.sql).
- Analysis, part 2 — how people ride: median casual ride 11.1 min vs 8.7 for members, 2.5 times more rides over 30 minutes, 3.4 times more round trips. Found that Divvy's filter for trips under a minute worked only for classic bikes: [docs/04_analyze.md](docs/04_analyze.md), [sql/08_how.sql](sql/08_how.sql).
- Analysis in Python: numbers match SQL; the duration difference is statistically significant (Mann-Whitney U test) but moderate — a random casual ride is longer than a random member ride in 59% of pairs; median difference 2.4 min (95% CI 2.40–2.43, bootstrap): [notebooks/01_duration_and_timing.ipynb](notebooks/01_duration_and_timing.ipynb).
- Analysis, part 3 — where people ride: casual riders start at the lakefront, the pier and museums, members in the business district; only 6 stations are in the top 20 of both. The top 10 casual stations give 11.5% of casual rides vs 6.2% for members: casual riders are easier to reach at a few places. Best spot for ads: Navy Pier (65.9k rides, 76% casual): [docs/04_analyze.md](docs/04_analyze.md), [sql/09_where.sql](sql/09_where.sql).
- Analysis, part 4 — "future members": 20.3% of casual rides (438k) look like commuting — weekdays, rush hours, up to 20 minutes. In winter the share is 28%: locals remain. 8 of their top 10 start stations are in the business district, among the members' top stations: [docs/04_analyze.md](docs/04_analyze.md), [sql/10_segment.sql](sql/10_segment.sql).
- Analysis, part 5 — membership economics: break-even calculator in [Google Sheets](https://docs.google.com/spreadsheets/d/1FPRLT6TwNDjSO_3SpfiXj70Azfu3HwWpu5DLDOzSKzQ) (copy: [excel/membership_calculator.xlsx](excel/membership_calculator.xlsx)). For a commuting casual rider on an e-bike, the membership pays off after 46 rides a year (about 1.5 a week) and saves about $800 a season: [docs/04_analyze.md](docs/04_analyze.md), [sql/11_economics.sql](sql/11_economics.sql).
- Dashboard, part 1: built four data marts in ClickHouse for Power BI (16k rows instead of 6 million, totals match) and a star-schema model with rider and bike dimensions: [docs/05_share.md](docs/05_share.md), [sql/12_marts.sql](sql/12_marts.sql).
- Power BI dashboard: two pages — how casual riders differ from members and which of them to convert. Dark theme, DAX measures, every number checked against SQL: [powerbi/cyclistic_dashboard.pbix](powerbi/cyclistic_dashboard.pbix), [PDF](powerbi/cyclistic_dashboard.pdf), [docs/05_share.md](docs/05_share.md) (screenshots above).


## Next
- Presentation and three recommendations for marketing.

## Structure
- `docs/` — problem statement, data description, cleaning log and analysis
- `sql/` — queries
- `notebooks/` — Python Jupyter notebooks
- `images/` — charts
- `excel/` — membership break-even calculator
- `powerbi/` — Power BI dashboard; its data marts are in `data/powerbi/`
