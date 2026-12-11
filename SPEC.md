# Employee Directory — Specification

> Status: **Implemented** · Version 1.0 · Spec-first: this document was written before the code, and the code and tests follow it. Any behavior change starts here.

## 1. Goal

A small Employee Management application that **lists all employees** and **highlights in green every employee who is active and has been with the organization for more than 5 years**.

- Backend: PHP 8.3+ / Laravel 13, REST JSON API
- Frontend: Flutter (web, Android, Windows)
- Database: SQLite by default (zero setup); MySQL works by changing `.env`

## 2. Glossary

| Term | Meaning |
|---|---|
| Active | `is_active = true` in the database. |
| Tenure | Time between `joining_date` and **today** (server date, app timezone). |
| More than 5 years | Tenure is **strictly greater** than 5 years, i.e. `joining_date < today − 5 years`. Someone whose 5th anniversary is today is **not** highlighted; from tomorrow they are. |
| Highlighted ("veteran") | Active **AND** tenure more than 5 years. |

## 3. Business rule (the core requirement)

```
is_highlighted = is_active AND joining_date < (today - 5 years)
```

| # | is_active | joining_date | Highlighted? |
|---|---|---|---|
| R1 | true | today − 5 years − 1 day | **Yes** |
| R2 | true | today − 5 years (exact anniversary) | No |
| R3 | true | today − 2 years | No |
| R4 | false | today − 10 years | No |
| R5 | false | today − 1 year | No |
| R6 | true | today − 5 years + 1 day | No |
| R7 | true | 29 Feb 2016, checked on 28/29 Feb 2021+ | Uses Carbon `subYears(5)` (no overflow), so it follows R1/R2. |

**Single source of truth:** the rule is computed **only in the backend** (`Employee::isHighlighted()`, plus a matching `highlighted()` query scope). The API sends `is_highlighted`; the Flutter app does not compute it again, it only renders it. This keeps web, mobile and any future client consistent.

## 4. Data model

```
departments 1 ──────< employees
(id, name)            (…, department_id → departments.id)
```

Table `departments`

| Column | Type | Rules |
|---|---|---|
| id | bigint PK | auto |
| name | string(80) | unique |
| created_at / updated_at | timestamps | |

Table `employees`

| Column | Type | Rules |
|---|---|---|
| id | bigint PK | auto |
| employee_code | string(20) | unique, e.g. `ZY-0001` |
| name | string(120) | required |
| email | string | unique, valid email |
| designation | string(120) | required |
| department_id | FK → departments.id | required, indexed, `restrict` on delete |
| joining_date | date | required, not in the future |
| is_active | boolean | default `true` |
| created_at / updated_at | timestamps | |

Indexes: `department_id`, `joining_date`, and a composite `(is_active, joining_date)` that serves the highlight rule's `WHERE is_active = 1 AND joining_date < ?`.

Eloquent relations: `Employee belongsTo Department`, `Department hasMany Employee`. Departments are a separate table (normalized) so a name is stored once and renaming is a single-row update. **The API JSON is unchanged:** `department` is still the department's name (a string).

Seed data: 18 employees with joining dates **relative to today**, so the boundary cases R1–R6 always hold whenever the seeder runs.

## 5. API

Base URL: `http://127.0.0.1:8000/api`. All responses are JSON. CORS is open for `api/*` so the Flutter web build can call it.

### 5.1 `GET /api/employees`

Returns **all** employees (no pagination: "display all employees" is the requirement and the dataset is small).

Query parameters (all optional):

| Param | Values | Effect |
|---|---|---|
| `search` | text | case-insensitive match on name, email, employee_code, designation |
| `status` | `active` \| `inactive` | filter by `is_active` |
| `department` | text | exact department |
| `highlighted` | `1` | only active employees with more than 5 years |
| `sort` | `name` (default) \| `joining_date` \| `-joining_date` \| `tenure` | `tenure` = longest-serving first |

Invalid values return **422** with Laravel's validation error body.

Response `200`:

```json
{
  "data": [
    {
      "id": 1,
      "employee_code": "ZY-0001",
      "name": "Aarav Mehta",
      "email": "aarav.mehta@zylu.test",
      "designation": "Engineering Manager",
      "department": "Engineering",
      "joining_date": "2017-03-14",
      "is_active": true,
      "years_of_service": 9.7,
      "tenure_label": "9 yrs 8 mos",
      "is_highlighted": true
    }
  ],
  "meta": { "count": 18, "highlight_rule": "Active and more than 5 years of service" }
}
```

### 5.2 `GET /api/employees/{id}`

One employee in the same shape (`{ "data": {...} }`). **404** if not found.

### 5.3 `GET /api/employees/stats`

```json
{ "data": { "total": 18, "active": 14, "inactive": 4, "highlighted": 7, "departments": ["Design", "Engineering", "..."] } }
```

## 6. Frontend (Flutter)

### 6.1 Screens

1. **Directory screen** (the only route)
   - Floating frosted-glass pill **top bar**: brand, refresh button, **hamburger button** that shows/hides the filter bar (mobile and desktop alike).
   - **Compact stat bar** (no big hero): Total · Active · Inactive · *Active 5+ yrs* (green).
   - **Filter bar** (toggled): search box, status chips (All / Active / Inactive / 5+ yrs ★), department dropdown, sort dropdown.
   - **Result count** ("18 employees"); no separate legend: each green card carries its own "5+ yrs · Active" badge and the stat bar labels the green tile.
   - **Active status**: a blinking green "live" dot in the Active pill.
   - **Employee grid**: 1 column on phones, 2 on tablets, 3 on desktop.
   - Tap a card to open a **detail sheet** with every field.
2. **States**: shimmering skeleton shaped like the cards, error card with *Retry*, empty state ("No employees match").

### 6.2 Employee card

- Initials avatar, name, designation, department chip, joining date, tenure label, status pill (Active / Inactive).
- **Highlighted card**: green-tinted glass fill (#18A743 at low opacity), solid green border, green "5+ yrs · Active" check badge. This is the requirement's "highlighted in green".
- Inactive card: lowered opacity and a grey status pill.

### 6.3 Visual style

Warm coral → lavender gradient backdrop with soft blurred colour blobs, glass panels (white 45–60% fill, white hairline border; a live backdrop blur only on overlays: the top bar and detail sheet), Quicksand headings with Inter body text, black and indigo (#3730A3) pill buttons, green (#18A743) success, yellow (#FFE300) accent, large radii (20–32 px).

### 6.4 Configuration

API base URL comes from `--dart-define=API_BASE_URL=...`. Default: `http://10.0.2.2:8000/api` on the Android emulator, `http://127.0.0.1:8000/api` everywhere else.

### 6.5 Architecture

```
lib/
  main.dart                  app + theme
  config.dart                API base URL
  models/employee.dart       Employee, EmployeeStats (fromJson)
  services/employee_api.dart HTTP client (injectable http.Client for tests)
  state/directory_controller.dart  ChangeNotifier: filters, loading/error, data
  theme/app_theme.dart       colours, text styles
  widgets/                   glass panel, background, stat bar, filter bar, card, detail sheet, states
  screens/directory_screen.dart
```

Filters are sent to the API (server-side filtering), with search debounced by 350 ms. A filter or search change refetches only the list; the company-wide stats are fetched on first load and on refresh/Retry.

## 7. Acceptance criteria

- [x] AC1 `GET /api/employees` returns every employee in the database.
- [x] AC2 Each employee has `is_highlighted` that follows rules R1–R6.
- [x] AC3 `highlighted=1` returns exactly the employees with `is_highlighted = true`.
- [x] AC4 Filters `status`, `department`, `search`, `sort` work; bad values give 422.
- [x] AC5 `GET /api/employees/{id}` returns 404 for an unknown id.
- [x] AC6 `stats` counts match the data.
- [x] AC7 The Flutter app shows all employees; highlighted ones are visibly green, others are not.
- [x] AC8 The app shows loading, error (with retry) and empty states.
- [x] AC9 Layout works from 360 px phones to wide desktops.
- [x] AC10 No N+1 queries: the list endpoint runs a **fixed number of queries** (2) however many employees exist; stats runs 2.

## 7a. Backend performance and ORM rules

| Rule | How |
|---|---|
| Eager-load relations | `Employee::with('department:id,name')`: 1 query for employees + 1 for their departments, never one per row |
| Lazy loading is an error | `Model::shouldBeStrict()` outside production: lazy loading, missing attributes and silently dropped mass-assignment all throw in dev and tests |
| Select only what the API returns | explicit `select([...])` on the list query; `show()` uses `loadMissing()` |
| Aggregate in SQL, not PHP | stats = one `COUNT`/`SUM` query that reuses `scopeHighlighted()` as a subquery (the rule is never copied) + one query for department names |
| Skip model hydration where models aren't needed | `toBase()` for the aggregate row, `pluck()` for names |
| Filter through the relation | `whereRelation('department', 'name', $name)`, backed by the unique index on `departments.name` |
| Index the hot filters | composite `(is_active, joining_date)`; `department_id`; unique `departments.name` |

## 8. Tests

- Backend: `php artisan test`: feature tests for AC1–AC6 and AC10, including the exact 5-year boundary (with time frozen by `Carbon::setTestNow`) and query-count assertions that prove there is no N+1.
- Frontend: `flutter test`: model parsing, and a widget test that a highlighted card is green and a normal card is not.

## 9. Out of scope (v1)

Authentication, create/edit/delete screens, pagination, photo uploads. The API and controller are laid out so these can be added without restructuring.
