# Zylu People: Employee Directory

**Laravel 13 (PHP) REST API + Flutter client.** It lists every employee and highlights in **green** each employee who is **active and has been with the organization for more than 5 years**.

Built for the *Zylu: AI-Native Full-Stack Engineer (Flutter + PHP)* exercise, with an AI coding agent (Claude Code) and a **specification-first** workflow: [`SPEC.md`](SPEC.md) was written first, then the code, then tests that check the spec.

---

## Screenshots

Running on a real Android phone.

| All employees (no filter) | Filter: 5+ yrs ★ (active, more than 5 years) | Filter: Inactive |
|---|---|---|
| ![All employees](screenshots/all-employees.jpg) | ![5+ years filter](screenshots/filter-5-plus-years.jpg) | ![Inactive filter](screenshots/filter-inactive.jpg) |

Green cards = active **and** more than 5 years with the organization.

---

## Contents

1. [What the app does](#1-what-the-app-does)
2. [Quick start (5 minutes)](#2-quick-start)
3. [Project structure](#3-project-structure)
4. [The core rule: who turns green](#4-the-core-rule-who-turns-green)
5. [Backend in detail (Laravel)](#5-backend-in-detail-laravel)
6. [API reference](#6-api-reference)
7. [Frontend in detail (Flutter)](#7-frontend-in-detail-flutter)
8. [UI design](#8-ui-design)
9. [Tests](#9-tests)
10. [Configuration and switching to MySQL](#10-configuration)
11. [Troubleshooting](#11-troubleshooting)
12. [How AI was used (spec-driven workflow)](#12-how-ai-was-used)
13. [Design decisions and trade-offs](#13-design-decisions-and-trade-offs)
14. [What I would add next](#14-what-i-would-add-next)

---

## 1. What the app does

| Feature | Details |
|---|---|
| Lists **all** employees | Name, role, department, employee code, joining date, tenure, status |
| **Green highlight** | Active **and** more than 5 years of service: green-tinted card, green border, "5+ yrs · Active" badge |
| Stat bar | Total · Active · Inactive · Active 5+ yrs (tap it to filter) |
| Search & filters | Search box, status chips (All / Active / Inactive / 5+ yrs ★), department, sort; opened with the ☰ button |
| Detail sheet | Tap a card to see every field and why it is or isn't highlighted |
| Robust states | Loading skeleton, error panel with *Retry*, empty state, pull-to-refresh |
| Responsive | 1 column on phones, 2 on tablets, 3 on desktop |
| Platforms | Flutter **Web (Chrome/Edge)**, **Android**, **Windows** |

---

## 2. Quick start

### Prerequisites

| Tool | Version used | Check |
|---|---|---|
| PHP | 8.3+ (Laravel 13 requirement), extensions `pdo_sqlite`, `sqlite3`, `mbstring`, `openssl` | `php -v`, `php -m` |
| Composer | 2.x | `composer -V` |
| Flutter | 3.38+ (built with 3.44, Dart 3.12) | `flutter --version` |
| Database | **SQLite**: nothing to install (MySQL optional, see §10) | |

### Step 1: start the backend (terminal 1)

```bash
cd backend
composer install
cp .env.example .env            # Windows PowerShell: copy .env.example .env
php artisan key:generate
php artisan migrate --seed      # creates database/database.sqlite (answer "yes" if asked) + 18 employees
php artisan serve --host=0.0.0.0 --port=8000   # reachable from emulators AND phones
```

Check it: open <http://127.0.0.1:8000/api/employees> in a browser. You should see JSON.

### Step 2: start the Flutter app (terminal 2)

```bash
cd frontend
flutter pub get
flutter run                     # any device: emulator, phone, Chrome, Windows
```

No configuration is needed. On start the app **finds the server by itself**, trying these addresses at once and using the first that answers:

| Running on | Address found automatically |
|---|---|
| Android Studio emulator | `http://10.0.2.2:8000/api` (the emulator's alias for your PC) |
| Genymotion emulator | `http://10.0.3.2:8000/api` |
| Real phone over USB / wireless debugging | `http://127.0.0.1:8000/api` after `adb reverse tcp:8000 tcp:8000` |
| Chrome / Edge / Windows / iOS simulator | `http://127.0.0.1:8000/api` |

**Real phone on Wi-Fi (no cable):** tap **Server address** on the error screen (or tap the round icon at the top left) and type your PC's IP, for example `192.168.1.25`. Port `8000` and `/api` are added for you. The app checks the address before accepting it and remembers it. The phone must be on the same Wi-Fi, and Windows Firewall must allow port 8000.

To bake an address into a build instead: `flutter run --dart-define=API_BASE_URL=http://192.168.1.25:8000/api`.

### Step 3: run the tests

```bash
cd backend  && php artisan test
cd frontend && flutter test
```

---

## 3. Project structure

```
zylu-employee-app/
├── SPEC.md                         ← the specification (source of truth)
├── README.md                       ← this file
│
├── backend/                        ← Laravel 13 API
│   ├── app/
│   │   ├── Models/Employee.php                 ★ business rule: isHighlighted() + scopeHighlighted(); belongsTo Department
│   │   ├── Models/Department.php               hasMany Employee
│   │   ├── Providers/AppServiceProvider.php    Model::shouldBeStrict() (lazy loading = error)
│   │   ├── Http/Controllers/Api/EmployeeController.php   index / show / stats (eager loading, 2 queries each)
│   │   ├── Http/Requests/ListEmployeesRequest.php        query validation (→ 422)
│   │   └── Http/Resources/EmployeeResource.php           JSON shape of one employee
│   ├── bootstrap/app.php           registers routes/api.php (+ JSON errors for /api/*)
│   ├── routes/api.php              GET /api/employees, /stats, /{id}
│   ├── database/
│   │   ├── migrations/2026_12_11_000000_create_employees_table.php
│   │   ├── migrations/2026_12_11_000001_normalize_departments.php   departments table + FK + data migration
│   │   ├── factories/EmployeeFactory.php, DepartmentFactory.php     for tests
│   │   └── seeders/EmployeeSeeder.php          18 demo employees, dates relative to today
│   └── tests/Feature/EmployeeApiTest.php       acceptance tests AC1–AC6 + AC10 (query counts)
│
└── frontend/                       ← Flutter app
    ├── lib/
    │   ├── main.dart                       MaterialApp + theme
    │   ├── config.dart                     API base URL (dart-define / per platform)
    │   ├── models/employee.dart            Employee + EmployeeStats (fromJson)
    │   ├── services/employee_api.dart      HTTP client, query builder, errors
    │   ├── state/directory_controller.dart ChangeNotifier: filters, loading, data
    │   ├── theme/app_theme.dart            colours, radii, fonts
    │   ├── screens/directory_screen.dart   the page: top bar, stats, filters, grid
    │   └── widgets/
    │       ├── glass.dart                  Glass panel, gradient backdrop, Pill
    │       ├── employee_card.dart          ★ the green highlight lives here
    │       ├── stat_bar.dart
    │       ├── filter_bar.dart
    │       ├── employee_detail_sheet.dart
    │       └── states.dart                 loading skeleton, message panel
    └── test/employee_test.dart             model + widget tests (AC7, AC8)
```

---

## 4. The core rule: who turns green

```
highlighted = is_active AND joining_date < (today − 5 years)
```

"More than 5 years" means **strictly more**. Someone on their exact 5th anniversary today is *not* highlighted yet; tomorrow they are.

| Employee | Active? | Joined | Green? | Why |
|---|---|---|---|---|
| Meera Pillai | ✅ | 5 years + 1 day ago | 🟩 **Yes** | active, more than 5 years |
| Sneha Kulkarni | ✅ | exactly 5 years ago | ⬜ No | exactly 5 is not *more than* 5 |
| Lakshmi Menon | ✅ | 1 day short of 5 years | ⬜ No | under 5 years |
| Suresh Babu | ❌ | 10 years ago | ⬜ No | inactive |
| Arjun Patel | ✅ | 2 years ago | ⬜ No | under 5 years |

The demo data contains every one of these cases, so you can see them in the UI.

### Where the rule lives, and why only there

The rule is written **once**, in the backend model, `backend/app/Models/Employee.php`:

```php
public static function highlightCutoff(): Carbon
{
    return Carbon::today()->subYears(self::HIGHLIGHT_YEARS);   // 5
}

public function isHighlighted(): bool          // used for the JSON flag
{
    return $this->is_active && $this->joining_date->lt(self::highlightCutoff());
}

public function scopeHighlighted(Builder $q)   // used for ?highlighted=1 and stats
{
    return $q->where('is_active', true)
             ->where('joining_date', '<', self::highlightCutoff()->toDateString());
}
```

- The API returns `"is_highlighted": true|false` for every employee.
- Flutter **only reads** that flag (`employee.isHighlighted`) and paints the card green. It never does date maths.
- Why: one source of truth. If the business changes "5 years" to "3 years", you change one constant and every client (web, Android, a future iOS app) agrees. Clients also cannot drift because of a wrong device clock or timezone.
- The PHP method and the SQL scope are tested against **the same cases**, so the filter and the flag can never disagree.

**Leap years:** Carbon's `subYears()` does not overflow, so someone who joined on 29 Feb 2016 has their 5-year cutoff on 28 Feb 2021 and is highlighted from 1 Mar 2021. This is tested.

---

## 5. Backend in detail (Laravel)

### Request flow

```
GET /api/employees?status=active&sort=tenure
   │
   ├─ routes/api.php ─────────────► EmployeeController@index
   ├─ ListEmployeesRequest ────────► validates query (bad value → 422 JSON)
   ├─ Eloquent query builder ──────► search / status / department / highlighted / sort
   │                                  + with('department:id,name')  (eager load)
   ├─ EmployeeResource ────────────► adds years_of_service, tenure_label, is_highlighted
   └─ JSON { data: [...], meta: { count, highlight_rule } }
```

### Data model

```
departments (id, name UNIQUE) 1 ───< employees (…, department_id FK, joining_date, is_active)
```

Departments are their own table (normalized): each name is stored once, and `Employee belongsTo Department` / `Department hasMany Employee`. The API still returns `"department": "Engineering"` as a string, so the JSON contract did not change.

### ORM and performance

| What | How | Proof |
|---|---|---|
| **No N+1 queries** | `Employee::with('department:id,name')` eager-loads departments in **one** extra query | test: the list runs **2 queries** with 10 or 50 employees |
| **Lazy loading is an error** | `Model::shouldBeStrict()` in `AppServiceProvider` (off in production): lazy loads, unselected attributes and non-fillable writes all throw | test: a lazy `$employee->department` throws `LazyLoadingViolationException` |
| **Only needed columns** | `select([...])` on the list; `department:id,name` on the relation | |
| **Stats in 1 aggregate query** | `COUNT(*)` + `SUM(CASE…)` + the highlight **scope as a subquery** (the rule is reused, not re-typed); `toBase()` skips model hydration | test: stats runs **2 queries** (was 4) |
| **Index-friendly rule** | plain `joining_date < ?` instead of `whereDate()`, which wraps the column in a function on SQLite | SQLite plan: `SEARCH employees USING COVERING INDEX employees_is_active_joining_date_index` |
| **Indexes** | composite `(is_active, joining_date)`, `department_id`, unique `departments.name` | |
| **Filter through the relation** | `whereRelation('department', 'name', …)` | |

### Files

- **Migrations**: `create_employees_table` builds the table; `normalize_departments` creates `departments`, **migrates existing rows** (name → `department_id`), drops the old text column and adds the composite index. It is fully reversible (`migrate:rollback` restores the text column with its data).
- **Model `Employee`**: casts `joining_date` to a date and `is_active` to a boolean. `department()` is a `belongsTo`. Holds the rule (above), `yearsOfService()` (days / 365.25, 1 decimal) and `tenureLabel()` ("6 yrs 4 mos").
- **Model `Department`**: `employees()` is a `hasMany`.
- **`ListEmployeesRequest`**: a FormRequest. `status ∈ {active, inactive}`, `sort ∈ {name, joining_date, -joining_date, tenure}`, `highlighted` boolean. Laravel answers 422 automatically on failure.
- **`EmployeeResource`**: decides the public JSON shape, so DB columns are not exposed one-to-one by accident.
- **`EmployeeController`**: `index`, `show` (route-model binding gives a 404 automatically) and `stats`. Search is case-insensitive using `LOWER(col) LIKE ?` with bound parameters, which is safe from SQL injection and works on SQLite and MySQL alike.
- **`bootstrap/app.php`**: registers `routes/api.php` (Laravel 11+ does not include it by default). Errors under `/api/*` are rendered as JSON.
- **CORS**: Laravel's built-in `HandleCors` middleware allows `api/*` from any origin by default, which is what the Flutter web dev server (random localhost port) needs. A test checks it.
- **Seeder**: 18 people across 5 departments. Departments are upserted once and mapped name → id (no lookup per employee). Dates are computed **relative to today**, so the boundary examples stay correct whenever you run it.

---

## 6. API reference

Base URL: `http://127.0.0.1:8000/api`

### `GET /employees`

| Query param | Example | Meaning |
|---|---|---|
| `search` | `search=priya` | name, email, code or designation contains (case-insensitive) |
| `status` | `status=active` | `active` or `inactive` |
| `department` | `department=Engineering` | exact match |
| `highlighted` | `highlighted=1` | only the green ones |
| `sort` | `sort=tenure` | `name` (default), `tenure` (longest first), `joining_date`, `-joining_date` |

```bash
curl "http://127.0.0.1:8000/api/employees?highlighted=1&sort=tenure"
```

```json
{
  "data": [
    {
      "id": 7,
      "employee_code": "ZY-0007",
      "name": "Vikram Rao",
      "email": "vikram.rao@zylu.test",
      "designation": "Sales Director",
      "department": "Sales",
      "joining_date": "2014-10-12",
      "is_active": true,
      "years_of_service": 12.2,
      "tenure_label": "12 yrs 1 mo",
      "is_highlighted": true
    }
  ],
  "meta": { "count": 7, "highlight_rule": "Active and more than 5 years of service" }
}
```

### `GET /employees/{id}`

`{ "data": { ...same shape... } }`, or **404** `{ "message": "..." }`.

### `GET /employees/stats`

```json
{ "data": { "total": 18, "active": 14, "inactive": 4, "highlighted": 7,
            "departments": ["Design", "Engineering", "Finance", "People", "Sales"] } }
```

### Errors

| Status | When |
|---|---|
| 422 | invalid query value, e.g. `?status=retired` → `{ "message": ..., "errors": { "status": [...] } }` |
| 404 | unknown employee id |

---

## 7. Frontend in detail (Flutter)

### Layers

```
DirectoryScreen (UI)
     │ listens to
DirectoryController (ChangeNotifier: query, employees, stats, state, error)
     │ calls
EmployeeApi (package:http: builds URL, timeout, error messages)
     │ returns
Employee / EmployeeStats (plain Dart models with fromJson)
```

- **No state-management package.** A single `ChangeNotifier` and a `ListenableBuilder` are enough for one screen, and it keeps the code easy to read. Riverpod or Bloc would be the next step if more screens are added.
- **Server-side filtering.** Every filter change sends a new request. Search is **debounced by 350 ms** so typing doesn't flood the API. A request counter drops slow, out-of-date responses, so results never flicker back to an older search.
- **Injectable HTTP client.** `EmployeeApi(client: MockClient(...))` lets widget tests run the real screen without a server.
- **Errors are readable.** If the server isn't running, the app says *"Cannot reach the API at … Is the Laravel server running?"* and offers *Retry*.
- **Config.** The API address is found at runtime: an address saved from the in-app **Server address** dialog, else `--dart-define=API_BASE_URL` if given, else the first of `10.0.2.2` / `10.0.3.2` / `127.0.0.1` (Android) or `127.0.0.1` / `localhost` (elsewhere) that answers. One build runs on any emulator or phone.

### Frontend performance

| What | Why | Proof |
|---|---|---|
| **Stats fetched once**, not on every filter change | the totals (18 / 14 / 4 / 7) are company-wide and don't depend on filters; a filter change now sends **1 request instead of 2**; refresh, pull-to-refresh and Retry still reload both | widget test counts the HTTP requests |
| **Live blur only where content passes behind** (top bar, detail sheet) | `BackdropFilter` is Flutter's most expensive effect and re-runs while scrolling; over the smooth gradient a plain translucent fill looks the same, so cards, stat tiles and panels use a plain fill (about 25 blurs → 1) | widget test: exactly one `BackdropFilter` on screen |
| **Background cached** in a `RepaintBoundary` | the 70 px blurred colour blobs are painted once and reused instead of redrawn when the list rebuilds | |
| **Lazy list** | `SliverList.builder` only builds the rows on screen | |
| **Debounced search + stale-response guard** | one request per pause in typing; slow old answers are dropped | |

### How the green card is drawn (`widgets/employee_card.dart`)

```dart
Glass(
  fill:   highlighted ? AppColors.highlightFill : AppColors.glassFill,   // mint 85% vs white 55%
  border: highlighted ? AppColors.green         : AppColors.glassBorder, // solid #18A743
  borderWidth: highlighted ? 2 : 1,
  ...
  if (highlighted) _VeteranBadge(),   // green "5+ yrs · Active" pill
)
```

The avatar also turns green, and inactive cards are slightly faded with a grey "Inactive" pill.

### Layout

`LayoutBuilder` picks 1 column below 700 px, 2 up to 1100 px, then 3, with content capped at 1240 px wide. Cards are laid out in rows inside an `IntrinsicHeight`, so cards in the same row share a height and stay aligned even when one has the extra green badge.

---

## 8. UI design

Modern **frosted-glass** look, styled after the Aumbram reference site:

| Token | Value |
|---|---|
| Background | warm gradient peach → coral → lavender → lilac, with blurred colour blobs |
| Panels | white 55% fill, white hairline border; a real 18 px backdrop blur only on the top bar and detail sheet (see Frontend performance) |
| Headings / body | **Quicksand** (bold) / **Inter**, via `google_fonts` |
| Primary | black `#121515` and indigo `#3730A3` pill buttons |
| Success / highlight | green `#18A743` |
| Accent | yellow `#FFE300` (logo, star, filter-active dot) |
| Radii | 22–32 px panels, full pills for chips and buttons |

Layout choices: **no big hero banner**. The page opens straight into a floating glass top bar and a compact stat bar. The **☰ hamburger** shows or hides the search and filter panel on every screen size, and shows a yellow dot when filters are active while the panel is closed. There is no separate legend: every green card says "5+ yrs · Active" on its own badge, and the green stat tile is labelled "Active 5+ yrs".

Motion (all of it turns off when the phone's "remove animations" setting is on): the Active pill has a blinking green live dot, cards slide in with a short stagger, stat numbers count up, cards shrink slightly when pressed, the 5+ yrs badge has a light sheen every few seconds, and loading shows a shimmering skeleton shaped like the real cards. The looping animations are synced to the clock, so every dot blinks together.

---

## 9. Tests

### Backend: `php artisan test`

`tests/Feature/EmployeeApiTest.php` freezes "today" with `Carbon::setTestNow('2026-06-15')` so results never depend on the real date.

| Test | Covers |
|---|---|
| `test_it_lists_all_employees` | AC1: every row returned, JSON shape |
| `test_highlight_rule` (7 data-provider cases) | AC2: rules R1–R6, checks model, API **and** SQL scope agree |
| `test_leap_day_joiner` | R7: 29 Feb joiner |
| `test_highlighted_filter_returns_exactly_highlighted_employees` | AC3 |
| `test_seeder_boundary_people` | demo data really contains the edge cases |
| `test_status_department_search_and_sort`, `test_invalid_filters_return_422` | AC4 |
| `test_show_returns_404_for_unknown_employee` | AC5 |
| `test_stats_match_data` | AC6 |
| `test_list_has_no_n_plus_one`, `test_filters_do_not_add_queries`, `test_show_and_stats_query_counts` | **AC10**: fixed query counts (no N+1) |
| `test_lazy_loading_is_an_error_outside_production`, `test_department_relations` | strict mode, `belongsTo` / `hasMany` |
| `test_stats_on_empty_database` | stats aggregate returns zeros, not nulls |
| `test_tenure_fields`, `test_cors_allows_flutter_web` | label maths, CORS |

Tests use an in-memory SQLite database (`phpunit.xml`), so your demo data is never touched.

### Frontend: `flutter test`

| Test | Covers |
|---|---|
| `Employee.fromJson parses every field` | model parsing, initials |
| `query maps the 5+ filter to highlighted=1` | URL building |
| `highlighted employee is green with a badge` | **AC7**: green fill, green border, badge present |
| `non-highlighted employee is not green` | **AC7**: no green, no badge |
| `screen lists all employees from the API at 1300 / 800 / 360 px` | full screen with a mocked HTTP client; **AC9**: no layout overflow on desktop, tablet or phone |
| `shows error panel with retry when API fails` | **AC8** |
| `screen survives a 0 px wide first frame` | Android first-frame crash regression |
| `a filter change refetches only the list, not the stats` | 1 request per filter change; refresh reloads both |
| `only the top bar uses a live blur, not every card` | no per-card `BackdropFilter` |

---

## 10. Configuration

### Backend `.env`

SQLite works out of the box (`DB_CONNECTION=sqlite`, file `backend/database/database.sqlite`).

**Switch to MySQL:**

```env
DB_CONNECTION=mysql
DB_HOST=127.0.0.1
DB_PORT=3306
DB_DATABASE=zylu_employees
DB_USERNAME=root
DB_PASSWORD=secret
```

```bash
php artisan migrate:fresh --seed
```

No code changes are needed: the queries are portable.

### Frontend

| Setting | How |
|---|---|
| API URL | `flutter run --dart-define=API_BASE_URL=http://host:port/api` |
| Build web | `flutter build web --dart-define=API_BASE_URL=https://api.example.com/api` → `build/web` |
| Build APK | `flutter build apk --dart-define=API_BASE_URL=...` |

---

## 11. Troubleshooting

| Symptom | Fix |
|---|---|
| App shows "Cannot reach the API" | Start `php artisan serve` and check <http://127.0.0.1:8000/api/employees> in the browser. |
| Emulator or phone can't connect | Start the server with `php artisan serve --host=0.0.0.0 --port=8000`. Emulators are found automatically. Real phone: run `adb reverse tcp:8000 tcp:8000`, or tap **Server address** and enter your PC's Wi-Fi IP (`ipconfig`), and allow port 8000 through the firewall. |
| `could not find driver` | Enable `extension=pdo_sqlite` and `extension=sqlite3` in `php.ini`. |
| `Database file ... does not exist` | `php artisan migrate --seed` and answer *yes* to create it, or create an empty `database/database.sqlite`. |
| `No application encryption key` | `php artisan key:generate` |
| Fonts look plain on first load | `google_fonts` downloads Quicksand/Inter at runtime, so the first launch needs internet. |
| Highlight count changed since yesterday | Expected: tenure depends on today's date. Re-seed to reset the demo boundaries: `php artisan migrate:fresh --seed`. |

---

## 12. How AI was used

Built with **Claude Code** (an agentic AI coding tool) using a spec-driven loop:

1. **Spec first.** I turned the brief into [`SPEC.md`](SPEC.md): glossary, the exact rule with boundary cases (R1–R7), data model, API contract, UI behaviour and numbered acceptance criteria (AC1–AC9), plus what is out of scope.
2. **Resolved ambiguity before coding.** "More than 5 years" was pinned down to *strictly more*, with exact-anniversary and leap-day cases, and the decision to compute it only on the server was recorded in the spec.
3. **Generated code against the spec.** Every file references the spec section it implements (e.g. `// SPEC §5.1`).
4. **Tests encode the acceptance criteria.** Each AC has a named test, and the rule table is a PHPUnit data provider.
5. **Reviewed and verified.** Ran `php artisan test`, `flutter analyze` and `flutter test`, called the API with real requests, and ran the app in a browser to check the green highlight visually.
6. **Understood the code.** The README sections above explain each layer, and the design decisions below explain *why*.

---

## 13. Design decisions and trade-offs

| Decision | Why | Trade-off |
|---|---|---|
| Rule computed on the server | One source of truth; immune to client clock/timezone | Needs a request to know the flag (fine, data comes from the API anyway) |
| SQL scope **and** PHP method | Filter/count in SQL, flag per row in PHP | Two implementations, so they are tested against the same cases |
| No pagination | Brief says "display all employees"; small dataset | For 10k+ rows add cursor pagination plus a lazy list |
| SQLite default | Reviewer can run it with zero setup | MySQL is one `.env` change away |
| ChangeNotifier, no Bloc/Riverpod | One screen, less boilerplate, easy to review | Would move to Riverpod as features grow |
| Server-side filtering | Same logic for every client; scales | A request per filter change (debounced) |
| Relative seed dates | Demo boundaries always correct | Counts can shift as real days pass; re-seed to reset |
| `google_fonts` at runtime | No font files in the repo | First launch needs internet |

---

## 14. What I would add next

- Create / edit / deactivate employees (POST/PATCH with FormRequests and a form sheet in Flutter)
- Authentication with Laravel Sanctum
- Pagination and an infinite-scroll list for large organizations
- Profile photos, CSV export, a dark theme
- CI: GitHub Actions running `php artisan test` and `flutter test` on every push
