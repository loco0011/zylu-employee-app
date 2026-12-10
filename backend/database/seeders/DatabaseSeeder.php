<?php

namespace Database\Seeders;

use Illuminate\Database\Seeder;

class DatabaseSeeder extends Seeder
{
    /**
     * php artisan db:seed  →  18 demo employees.
     */
    public function run(): void
    {
        $this->call(EmployeeSeeder::class);
    }
}
