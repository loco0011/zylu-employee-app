<?php

namespace Database\Factories;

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
            'department' => fake()->randomElement(['Engineering', 'Design', 'Finance', 'People']),
            'joining_date' => fake()->dateTimeBetween('-12 years', '-1 month')->format('Y-m-d'),
            'is_active' => true,
        ];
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
