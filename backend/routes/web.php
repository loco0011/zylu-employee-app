<?php

use Illuminate\Support\Facades\Route;

// This backend is a JSON API only (the UI is the Flutter app), so the root
// URL just points to the endpoints instead of rendering a web page.
Route::get('/', fn () => response()->json([
    'name' => 'Zylu Employee Directory API',
    'endpoints' => ['/api/employees', '/api/employees/stats', '/api/employees/{id}'],
]));
