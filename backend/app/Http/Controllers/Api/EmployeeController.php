<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\ListEmployeesRequest;
use App\Http\Resources\EmployeeResource;
use App\Models\Department;
use App\Models\Employee;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;

class EmployeeController extends Controller
{
    /** Columns the API returns (SPEC §5.1). department_id is needed for eager loading. */
    private const LIST_COLUMNS = [
        'id', 'employee_code', 'name', 'email', 'designation',
        'department_id', 'joining_date', 'is_active',
    ];

    /**
     * GET /api/employees — all employees, optionally filtered (SPEC §5.1).
     *
     * Always 2 queries, however many rows (SPEC AC10):
     *   1. SELECT <columns> FROM employees WHERE … ORDER BY …
     *   2. SELECT id, name FROM departments WHERE id IN (…)   ← eager load
     */
    public function index(ListEmployeesRequest $request): AnonymousResourceCollection
    {
        $employees = Employee::query()
            ->select(self::LIST_COLUMNS)
            ->with('department:id,name')
            ->when(trim((string) $request->input('search')), function ($q, string $search) {
                // Bound parameters: safe from SQL injection. LOWER() keeps the
                // match case-insensitive on SQLite, MySQL and PostgreSQL alike.
                $like = '%'.mb_strtolower($search).'%';
                $q->where(function ($q) use ($like) {
                    foreach (['name', 'email', 'employee_code', 'designation'] as $col) {
                        $q->orWhereRaw("LOWER($col) LIKE ?", [$like]);
                    }
                });
            })
            ->when($request->input('status'), fn ($q, string $status) => $q->where('is_active', $status === 'active'))
            ->when($request->input('department'), fn ($q, string $name) => $q->whereRelation('department', 'name', $name))
            ->when($request->boolean('highlighted'), fn ($q) => $q->highlighted())
            ->tap(fn ($q) => match ($request->input('sort', 'name')) {
                'joining_date', 'tenure' => $q->orderBy('joining_date')->orderBy('name'), // tenure = longest first
                '-joining_date' => $q->orderByDesc('joining_date')->orderBy('name'),
                default => $q->orderBy('name'),
            })
            ->get();

        return EmployeeResource::collection($employees)->additional([
            'meta' => [
                'count' => $employees->count(),
                'highlight_rule' => 'Active and more than '.Employee::HIGHLIGHT_YEARS.' years of service',
            ],
        ]);
    }

    /**
     * GET /api/employees/{employee} — one employee, 404 if missing (SPEC §5.2).
     * Route-model binding loads the row; loadMissing() adds the department (1 query).
     */
    public function show(Employee $employee): EmployeeResource
    {
        return new EmployeeResource($employee->loadMissing('department:id,name'));
    }

    /**
     * GET /api/employees/stats — counters for the stat bar (SPEC §5.3).
     *
     * 2 queries instead of 4:
     *   1. one aggregate row: COUNT(*), SUM(active), and the highlight scope as a
     *      subquery, so the business rule is reused, never re-typed;
     *   2. department names from the (small, indexed) departments table.
     */
    public function stats(): JsonResponse
    {
        $counts = Employee::query()
            ->toBase() // a plain row, no model hydration
            ->selectRaw('COUNT(*) AS total')
            ->selectRaw('COALESCE(SUM(CASE WHEN is_active = ? THEN 1 ELSE 0 END), 0) AS active', [true])
            ->selectSub(Employee::highlighted()->toBase()->selectRaw('COUNT(*)'), 'highlighted')
            ->first();

        $total = (int) $counts->total;
        $active = (int) $counts->active;

        return response()->json([
            'data' => [
                'total' => $total,
                'active' => $active,
                'inactive' => $total - $active,
                'highlighted' => (int) $counts->highlighted,
                'departments' => Department::query()->orderBy('name')->pluck('name'),
            ],
        ]);
    }
}
