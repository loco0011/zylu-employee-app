<?php

namespace Tests\Feature;

use App\Models\Department;
use App\Models\Employee;
use Database\Seeders\EmployeeSeeder;
use Illuminate\Database\LazyLoadingViolationException;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\DB;
use PHPUnit\Framework\Attributes\DataProvider;
use Tests\TestCase;

/**
 * Acceptance criteria AC1–AC6 and AC10 from SPEC.md §7.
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
        Employee::factory()->inDepartment('Design')->create(['name' => 'Zara Old', 'joining_date' => '2010-01-01']);
        Employee::factory()->inDepartment('Engineering')->create(['name' => 'Adam New', 'joining_date' => '2025-01-01']);
        Employee::factory()->inDepartment('Design')->inactive()->create(['name' => 'Mia Gone', 'designation' => 'Illustrator']);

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

    // ---- AC10: ORM / performance -------------------------------------------

    /** Counts the SQL queries an HTTP call runs. */
    private function queriesFor(string $uri): int
    {
        DB::flushQueryLog();
        DB::enableQueryLog();
        $this->getJson($uri)->assertOk();
        $count = count(DB::getQueryLog());
        DB::disableQueryLog();

        return $count;
    }

    public function test_list_has_no_n_plus_one(): void
    {
        foreach (['A', 'B', 'C', 'D', 'E'] as $dept) {
            Employee::factory()->count(2)->inDepartment($dept)->create();
        }
        $few = $this->queriesFor('/api/employees');

        foreach (['F', 'G', 'H', 'I', 'J'] as $dept) {
            Employee::factory()->count(8)->inDepartment($dept)->create();
        }
        $many = $this->queriesFor('/api/employees');

        // 1 query for employees + 1 eager load for departments, 10 or 50 rows alike.
        $this->assertSame(2, $few);
        $this->assertSame(2, $many);
        $this->getJson('/api/employees')->assertJsonCount(50, 'data');
    }

    public function test_filters_do_not_add_queries(): void
    {
        $this->seed(EmployeeSeeder::class);

        $this->assertSame(2, $this->queriesFor('/api/employees?department=Engineering&status=active&search=a&sort=tenure'));
        $this->assertSame(2, $this->queriesFor('/api/employees?highlighted=1'));
    }

    public function test_show_and_stats_query_counts(): void
    {
        $this->seed(EmployeeSeeder::class);

        $this->assertSame(2, $this->queriesFor('/api/employees/1'));   // binding + department
        $this->assertSame(2, $this->queriesFor('/api/employees/stats')); // aggregate + names
    }

    public function test_stats_on_empty_database(): void
    {
        $this->getJson('/api/employees/stats')
            ->assertOk()
            ->assertExactJson(['data' => [
                'total' => 0, 'active' => 0, 'inactive' => 0, 'highlighted' => 0, 'departments' => [],
            ]]);
    }

    public function test_lazy_loading_is_an_error_outside_production(): void
    {
        Employee::factory()->count(2)->create();

        $this->expectException(LazyLoadingViolationException::class);
        Employee::all()->each(fn (Employee $e) => $e->department->name); // the N+1 pattern
    }

    public function test_department_relations(): void
    {
        $e = Employee::factory()->inDepartment('Design')->create();

        $design = Department::where('name', 'Design')->first();
        $this->assertTrue($e->department()->first()->is($design));
        $this->assertSame([$e->id], $design->employees()->pluck('id')->all());
    }

    public function test_root_url_points_to_the_api(): void
    {
        $this->getJson('/')
            ->assertOk()
            ->assertJsonPath('endpoints.0', '/api/employees');
    }

    public function test_cors_allows_flutter_web(): void
    {
        $this->getJson('/api/employees', ['Origin' => 'http://localhost:5555'])
            ->assertHeader('Access-Control-Allow-Origin', '*');
    }
}
