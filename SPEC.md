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

Table `employees`

| Column | Type | Rules |
|---|---|---|
| id | bigint PK | auto |
| employee_code | string(20) | unique, e.g. `ZY-0001` |
| name | string(120) | required |
| email | string | unique, valid email |
| designation | string(120) | required |
| department | string(80) | required |
| joining_date | date | required, not in the future |
| is_active | boolean | default `true` |
| created_at / updated_at | timestamps | |

Indexes: `department`, `is_active`, `joining_date`.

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
   - **Legend**: a green swatch reading "Active & more than 5 years".
   - **Employee grid**: 1 column on phones, 2 on tablets, 3 on desktop.
   - Tap a card to open a **detail sheet** with every field.
2. **States**: loading skeleton, error card with *Retry*, empty state ("No employees match").

### 6.2 Employee card

- Initials avatar, name, designation, department chip, joining date, tenure label, status pill (Active / Inactive).
- **Highlighted card**: green-tinted glass fill (#18A743 at low opacity), solid green border, green "5+ yrs · Active" check badge. This is the requirement's "highlighted in green".
- Inactive card: lowered opacity and a grey status pill.

### 6.3 Visual style

Warm coral → lavender gradient backdrop with soft blurred colour blobs, frosted-glass panels (white 45–60% fill, white hairline border, backdrop blur), Quicksand headings with Inter body text, black and indigo (#3730A3) pill buttons, green (#18A743) success, yellow (#FFE300) accent, large radii (20–32 px).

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

Filters are sent to the API (server-side filtering), with search debounced by 350 ms.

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

## 8. Tests

- Backend: `php artisan test`: feature tests for AC1–AC6, including the exact 5-year boundary (with time frozen by `Carbon::setTestNow`).
- Frontend: `flutter test`: model parsing, and a widget test that a highlighted card is green and a normal card is not.

## 9. Out of scope (v1)

Authentication, create/edit/delete screens, pagination, photo uploads. The API and controller are laid out so these can be added without restructuring.
