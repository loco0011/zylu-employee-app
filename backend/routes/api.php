<?php

use App\Http\Controllers\Api\EmployeeController;
use Illuminate\Support\Facades\Route;

// SPEC §5 — all routes are prefixed with /api by bootstrap/app.php.
// "stats" is declared before "{employee}" so it is not read as an id.
Route::get('/employees', [EmployeeController::class, 'index']);
Route::get('/employees/stats', [EmployeeController::class, 'stats']);
Route::get('/employees/{employee}', [EmployeeController::class, 'show'])->whereNumber('employee');
