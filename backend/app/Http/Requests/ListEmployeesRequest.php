<?php

namespace App\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;

/**
 * Query parameters of GET /api/employees (SPEC §5.1). Bad values → 422.
 */
class ListEmployeesRequest extends FormRequest
{
    public const SORTS = ['name', 'joining_date', '-joining_date', 'tenure'];

    public function authorize(): bool
    {
        return true; // public read-only API (auth is out of scope, SPEC §9)
    }

    public function rules(): array
    {
        return [
            'search' => ['nullable', 'string', 'max:100'],
            'status' => ['nullable', 'in:active,inactive'],
            'department' => ['nullable', 'string', 'max:80'],
            'highlighted' => ['nullable', 'boolean'],
            'sort' => ['nullable', 'in:'.implode(',', self::SORTS)],
        ];
    }
}
