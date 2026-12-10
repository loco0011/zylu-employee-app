<?php

namespace Database\Seeders;

use App\Models\Department;
use App\Models\Employee;
use Illuminate\Database\Seeder;
use Illuminate\Support\Carbon;

/**
 * 18 demo employees (SPEC §4). Joining dates are RELATIVE to today, so the
 * boundary cases (exactly 5 years, 5 years + 1 day, ...) are always true
 * whenever the seeder runs.
 */
class EmployeeSeeder extends Seeder
{
    public function run(): void
    {
        $today = Carbon::today();

        // [name, designation, department, years ago, extra days ago, active]
        $rows = [
            ['Aarav Mehta',      'Engineering Manager',    'Engineering', 9, 40,  true],  // highlighted
            ['Priya Nair',       'Senior Product Designer', 'Design',     7, 120, true],  // highlighted
            ['Rohan Iyer',       'Lead Backend Engineer',  'Engineering', 6, 15,  true],  // highlighted
            ['Ananya Das',       'Finance Controller',     'Finance',     11, 3,  true],  // highlighted
            ['Kabir Singh',      'Head of People',         'People',      8, 200, true],  // highlighted
            ['Meera Pillai',     'QA Lead',                'Engineering', 5, 1,   true],  // highlighted: 5 yrs + 1 day (R1)
            ['Vikram Rao',       'Sales Director',         'Sales',       12, 60, true],  // highlighted
            ['Sneha Kulkarni',   'Flutter Developer',      'Engineering', 5, 0,   true],  // NOT: exactly 5 yrs today (R2)
            ['Arjun Patel',      'Data Analyst',           'Finance',     2, 90,  true],  // NOT: under 5 yrs (R3)
            ['Ishita Sharma',    'UX Researcher',          'Design',      1, 30,  true],
            ['Dev Malhotra',     'DevOps Engineer',        'Engineering', 3, 180, true],
            ['Neha Joshi',       'Talent Partner',         'People',      0, 75,  true],
            ['Farhan Qureshi',   'Account Executive',      'Sales',       4, 300, true],  // NOT: 4y 10m
            ['Lakshmi Menon',    'Laravel Developer',      'Engineering', 4, 364, true],  // NOT: 1 day short of 5y (R6)
            ['Suresh Babu',      'Payroll Specialist',     'Finance',     10, 10, false], // NOT: inactive veteran (R4)
            ['Pooja Reddy',      'Visual Designer',        'Design',      6, 45,  false], // NOT: inactive veteran (R4)
            ['Karan Verma',      'Support Engineer',       'Engineering', 1, 100, false], // NOT: inactive newer (R5)
            ['Tanvi Bhatt',      'Office Manager',         'People',      2, 20,  false],
        ];

        // Departments first: one row per name, then a name → id map (2 queries,
        // not one lookup per employee).
        $names = collect($rows)->pluck(2)->unique()->sort()->values();
        Department::upsert($names->map(fn ($n) => ['name' => $n])->all(), ['name']);
        $departmentIds = Department::whereIn('name', $names)->pluck('id', 'name');

        foreach ($rows as $i => [$name, $designation, $department, $years, $days, $active]) {
            $slug = strtolower(str_replace(' ', '.', $name));

            Employee::updateOrCreate(
                ['employee_code' => sprintf('ZY-%04d', $i + 1)],
                [
                    'name' => $name,
                    'email' => "{$slug}@zylu.test",
                    'designation' => $designation,
                    'department_id' => $departmentIds[$department],
                    'joining_date' => $today->copy()->subYears($years)->subDays($days)->toDateString(),
                    'is_active' => $active,
                ],
            );
        }
    }
}
