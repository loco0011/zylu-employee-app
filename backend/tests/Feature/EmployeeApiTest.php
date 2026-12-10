<?php

namespace Tests\Feature;

use App\Models\Employee;
use Database\Seeders\EmployeeSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Carbon;
use PHPUnit\Framework\Attributes\DataProvider;
use Tests\TestCase;

/**
 * Acceptance criteria AC1–AC6 from SPEC.md §7.
 */
class EmployeeApiTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        Carbon::setTestNow('2026-06-15 10:00:00'); // freeze "today"
    }

    protected function tearDown(): void
    {
        Carbon::setTestNow();
        parent::tearDown();
    }

    // AC1
    public function test_it_lists_all_employees(): void
    {
        Employee::factory()->count(4)->create();
        Employee::factory()->count(2)->inactive()->create();

        $this->getJson('/api/employees')
            ->assertOk()
            ->assertJsonCount(6, 'data')
            ->assertJsonPath('meta.count', 6)
            ->assertJsonStructure(['data' => [[
                'id', 'employee_code', 'name', 'email', 'designation', 'department',
                'joining_date', 'is_active', 'years_of_service', 'tenure_label', 'is_highlighted',
            ]]]);
    }

    /** SPEC §3 rule table R1–R6. [active, joining_date, expected] with today = 2026-06-15 */
    public static function ruleCases(): array
    {
        return [
            'R1 active, 5y + 1 day' => [true, '2021-06-14', true],
            'R2 active, exactly 5y' => [true, '2021-06-15', false],
            'R3 active, 2y' => [true, '2024-06-15', false],
            'R4 inactive, 10y' => [false, '2016-06-15', false],
            'R5 inactive, 1y' => [false, '2025-06-15', false],
            'R6 active, 5y - 1 day' => [true, '2021-06-16', false],
            'active, 12y' => [true, '2014-01-01', true],
        ];
    }

    // AC2
    #[DataProvider('ruleCases')]
    public function test_highlight_rule(bool $active, string $joined, bool $expected): void
    {
        $e = Employee::factory()->create(['is_active' => $active, 'joining_date' => $joined]);

        $this->assertSame($expected, $e->isHighlighted());
        $this->getJson("/api/employees/{$e->id}")
            ->assertOk()
            ->assertJsonPath('data.is_highlighted', $expected);
        // the query scope must agree with the PHP method
        $this->assertSame($expected, Employee::highlighted()->whereKey($e->id)->exists());
    }

    public function test_leap_day_joiner(): void
    {
        Carbon::setTestNow('2021-02-28');
        $e = Employee::factory()->create(['joining_date' => '2016-02-29']);
        $this->assertFalse($e->isHighlighted(), 'cutoff 2016-02-28: not yet more than 5y');

        Carbon::setTestNow('2021-03-01');
        $this->assertTrue($e->fresh()->isHighlighted());
    }

    // AC3
    public function test_highlighted_filter_returns_exactly_highlighted_employees(): void
    {
        $this->seed(EmployeeSeeder::class);

        $all = collect($this->getJson('/api/employees')->json('data'));
        $expected = $all->where('is_highlighted', true)->pluck('id')->sort()->values()->all();

        $filtered = collect($this->getJson('/api/employees?highlighted=1')->json('data'));

        $this->assertNotEmpty($expected);
        $this->assertSame($expected, $filtered->pluck('id')->sort()->values()->all());
        $this->assertTrue($filtered->every(fn ($e) => $e['is_active'] && $e['is_highlighted']));
    }

    public function test_seeder_boundary_people(): void
    {
        $this->seed(EmployeeSeeder::class);
        $byName = collect($this->getJson('/api/employees')->json('data'))->keyBy('name');

        $this->assertTrue($byName['Meera Pillai']['is_highlighted']);   // 5y + 1d
        $this->assertFalse($byName['Sneha Kulkarni']['is_highlighted']); // exactly 5y
        $this->assertFalse($byName['Lakshmi Menon']['is_highlighted']);  // 5y - 1d
        $this->assertFalse($byName['Suresh Babu']['is_highlighted']);    // inactive
        $this->assertCount(7, $byName->where('is_highlighted', true));
    }

    // AC4
    public function test_status_department_search_and_sort(): void
    {
        Employee::factory()->create(['name' => 'Zara Old', 'department' => 'Design', 'joining_date' => '2010-01-01']);
        Employee::factory()->create(['name' => 'Adam New', 'department' => 'Engineering', 'joining_date' => '2025-01-01']);
        Employee::factory()->inactive()->create(['name' => 'Mia Gone', 'department' => 'Design', 'designation' => 'Illustrator']);

        $this->getJson('/api/employees?status=active')->assertJsonCount(2, 'data');
        $this->getJson('/api/employees?status=inactive')
            ->assertJsonCount(1, 'data')->assertJsonPath('data.0.name', 'Mia Gone');
        $this->getJson('/api/employees?department=Design')->assertJsonCount(2, 'data');
        $this->getJson('/api/employees?search=illus')
            ->assertJsonCount(1, 'data')->assertJsonPath('data.0.name', 'Mia Gone');
        $this->getJson('/api/employees?search=ZARA')->assertJsonPath('data.0.name', 'Zara Old');

        $this->getJson('/api/employees')->assertJsonPath('data.0.name', 'Adam New'); // by name
        $this->getJson('/api/employees?sort=tenure')->assertJsonPath('data.0.name', 'Zara Old');
        $this->getJson('/api/employees?sort=-joining_date')->assertJsonPath('data.0.name', 'Adam New');
    }

    public function test_invalid_filters_return_422(): void
    {
        $this->getJson('/api/employees?status=retired')->assertStatus(422)->assertJsonValidationErrors('status');
        $this->getJson('/api/employees?sort=salary')->assertStatus(422)->assertJsonValidationErrors('sort');
        $this->getJson('/api/employees?highlighted=maybe')->assertStatus(422);
    }

    // AC5
    public function test_show_returns_404_for_unknown_employee(): void
    {
        $this->getJson('/api/employees/999')->assertNotFound();
    }

    // AC6
    public function test_stats_match_data(): void
    {
        $this->seed(EmployeeSeeder::class);

        $this->getJson('/api/employees/stats')
            ->assertOk()
            ->assertJsonPath('data.total', 18)
            ->assertJsonPath('data.active', 14)
            ->assertJsonPath('data.inactive', 4)
            ->assertJsonPath('data.highlighted', 7)
            ->assertJsonPath('data.departments', ['Design', 'Engineering', 'Finance', 'People', 'Sales']);
    }

    public function test_tenure_fields(): void
    {
        $e = Employee::factory()->create(['joining_date' => '2020-02-15']); // 6y 4m before 2026-06-15

        $this->getJson("/api/employees/{$e->id}")
            ->assertJsonPath('data.tenure_label', '6 yrs 4 mos')
            ->assertJsonPath('data.years_of_service', 6.3);
    }

    public function test_cors_allows_flutter_web(): void
    {
        $this->getJson('/api/employees', ['Origin' => 'http://localhost:5555'])
            ->assertHeader('Access-Control-Allow-Origin', '*');
    }
}
