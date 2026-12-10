<?php

namespace App\Http\Resources;

use App\Models\Employee;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * JSON shape of one employee (SPEC §5.1).
 *
 * @mixin Employee
 */
class EmployeeResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'employee_code' => $this->employee_code,
            'name' => $this->name,
            'email' => $this->email,
            'designation' => $this->designation,
            // Eager-loaded by the controller; under strict mode a lazy load here would throw.
            'department' => $this->department->name,
            'joining_date' => $this->joining_date->toDateString(),
            'is_active' => $this->is_active,
            'years_of_service' => $this->yearsOfService(),
            'tenure_label' => $this->tenureLabel(),
            'is_highlighted' => $this->isHighlighted(),
        ];
    }
}
