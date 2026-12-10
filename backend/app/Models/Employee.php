<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Support\Carbon;

/**
 * @property int $id
 * @property string $employee_code
 * @property string $name
 * @property string $email
 * @property string $designation
 * @property string $department
 * @property Carbon $joining_date
 * @property bool $is_active
 */
class Employee extends Model
{
    /** @use HasFactory<\Database\Factories\EmployeeFactory> */
    use HasFactory;

    /** SPEC §3: "more than 5 years". */
    public const HIGHLIGHT_YEARS = 5;

    protected $fillable = [
        'employee_code',
        'name',
        'email',
        'designation',
        'department',
        'joining_date',
        'is_active',
    ];

    protected function casts(): array
    {
        return [
            'joining_date' => 'date',
            'is_active' => 'boolean',
        ];
    }

    /**
     * Latest joining date that still counts as "more than 5 years".
     * Anyone who joined strictly before this date qualifies.
     * subYears() uses no-overflow, so 29 Feb maps to 28 Feb (SPEC R7).
     */
    public static function highlightCutoff(): Carbon
    {
        return Carbon::today()->subYears(self::HIGHLIGHT_YEARS);
    }

    /**
     * THE business rule (SPEC §3): active AND more than 5 years of service.
     * This is the single source of truth; clients only display the result.
     */
    public function isHighlighted(): bool
    {
        return $this->is_active
            && $this->joining_date->lt(self::highlightCutoff());
    }

    /** Same rule as a query, so filtering and counting agree with isHighlighted(). */
    public function scopeHighlighted(Builder $query): Builder
    {
        return $query->where('is_active', true)
            ->whereDate('joining_date', '<', self::highlightCutoff()->toDateString());
    }

    /** Fractional years of service, e.g. 6.4. */
    public function yearsOfService(): float
    {
        $days = $this->joining_date->diffInDays(Carbon::today(), false);

        return round(max(0, $days) / 365.25, 1);
    }

    /** Human label, e.g. "6 yrs 4 mos", "8 mos", "New". */
    public function tenureLabel(): string
    {
        $diff = $this->joining_date->diff(Carbon::today());
        if ($diff->invert) {
            return 'New';
        }

        $parts = [];
        if ($diff->y > 0) {
            $parts[] = $diff->y.' '.($diff->y === 1 ? 'yr' : 'yrs');
        }
        if ($diff->m > 0) {
            $parts[] = $diff->m.' '.($diff->m === 1 ? 'mo' : 'mos');
        }

        return $parts ? implode(' ', $parts) : 'New';
    }
}
