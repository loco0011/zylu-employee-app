<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\ListEmployeesRequest;
use App\Http\Resources\EmployeeResource;
use App\Models\Employee;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;

class EmployeeController extends Controller
{
    /**
     * GET /api/employees — all employees, optionally filtered (SPEC §5.1).
     */
    public function index(ListEmployeesRequest $request): AnonymousResourceCollection
    {
        $query = Employee::query();

        if ($search = trim((string) $request->input('search'))) {
            $like = '%'.mb_strtolower($search).'%';
            $query->where(function ($q) use ($like) {
                foreach (['name', 'email', 'employee_code', 'designation'] as $col) {
                    $q->orWhereRaw("LOWER($col) LIKE ?", [$like]);
                }
            });
        }

        if ($status = $request->input('status')) {
            $query->where('is_active', $status === 'active');
        }

        if ($department = $request->input('department')) {
            $query->where('department', $department);
        }

        if ($request->boolean('highlighted')) {
            $query->highlighted();
        }

        match ($request->input('sort', 'name')) {
            'joining_date' => $query->orderBy('joining_date')->orderBy('name'),
            '-joining_date' => $query->orderByDesc('joining_date')->orderBy('name'),
            'tenure' => $query->orderBy('joining_date')->orderBy('name'), // longest first
            default => $query->orderBy('name'),
        };

        $employees = $query->get();

        return EmployeeResource::collection($employees)->additional([
            'meta' => [
                'count' => $employees->count(),
                'highlight_rule' => 'Active and more than '.Employee::HIGHLIGHT_YEARS.' years of service',
            ],
        ]);
    }

    /**
     * GET /api/employees/{employee} — one employee, 404 if missing (SPEC §5.2).
     */
    public function show(Employee $employee): EmployeeResource
    {
        return new EmployeeResource($employee);
    }

    /**
     * GET /api/employees/stats — counters for the stat bar (SPEC §5.3).
     */
    public function stats(): JsonResponse
    {
        $active = Employee::where('is_active', true)->count();
        $total = Employee::count();

        return response()->json([
            'data' => [
                'total' => $total,
                'active' => $active,
                'inactive' => $total - $active,
                'highlighted' => Employee::highlighted()->count(),
                'departments' => Employee::query()
                    ->distinct()
                    ->orderBy('department')
                    ->pluck('department')
                    ->values(),
            ],
        ]);
    }
}
