<?php

namespace Database\Factories;

use App\Models\Department;
use App\Models\Employee;
use Illuminate\Database\Eloquent\Factories\Factory;
use Illuminate\Support\Carbon;

/**
 * @extends Factory<Employee>
 */
class EmployeeFactory extends Factory
{
    protected $model = Employee::class;

    public function definition(): array
    {
        return [
            'employee_code' => 'ZY-'.fake()->unique()->numerify('####'),
            'name' => fake()->name(),
            'email' => fake()->unique()->safeEmail(),
            'designation' => fake()->randomElement(['Engineer', 'Designer', 'Analyst', 'Manager']),
            // Reuse a few named departments instead of one new row per employee.
            'department_id' => fn () => Department::firstOrCreate([
                'name' => fake()->randomElement(['Engineering', 'Design', 'Finance', 'People']),
            ])->id,
            'joining_date' => fake()->dateTimeBetween('-12 years', '-1 month')->format('Y-m-d'),
            'is_active' => true,
        ];
    }

    public function inDepartment(string $name): static
    {
        return $this->state(fn () => [
            'department_id' => Department::firstOrCreate(['name' => $name])->id,
        ]);
    }

    public function inactive(): static
    {
        return $this->state(['is_active' => false]);
    }

    /** Joined exactly this long ago (relative to today). */
    public function joined(int $years, int $days = 0): static
    {
        return $this->state([
            'joining_date' => Carbon::today()->subYears($years)->subDays($days)->toDateString(),
        ]);
    }
}
