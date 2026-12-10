<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

/**
 * SPEC §4: move departments into their own table (employees.department text
 * → employees.department_id FK) and add the composite index used by the
 * highlight rule. Existing rows are migrated, not lost.
 */
return new class extends Migration
{
    public function up(): void
    {
        Schema::create('departments', function (Blueprint $table) {
            $table->id();
            $table->string('name', 80)->unique();
            $table->timestamps();
        });

        // 1. One department row per distinct name already in use.
        $now = now();
        $names = DB::table('employees')->distinct()->orderBy('department')->pluck('department');
        DB::table('departments')->insert(
            $names->map(fn ($name) => ['name' => $name, 'created_at' => $now, 'updated_at' => $now])->all()
        );

        // 2. Link employees to their department (nullable until back-filled).
        Schema::table('employees', function (Blueprint $table) {
            $table->foreignId('department_id')->nullable()->after('designation')
                ->constrained()->restrictOnDelete();
        });

        DB::table('employees')->update([
            'department_id' => DB::table('departments')
                ->select('id')
                ->whereColumn('departments.name', 'employees.department')
                ->limit(1),
        ]);

        // 3. Drop the old text column; the FK becomes required.
        //    (is_active, joining_date) replaces the single is_active index:
        //    it serves WHERE is_active = ? AND joining_date < ? (the highlight rule).
        Schema::table('employees', function (Blueprint $table) {
            $table->dropIndex(['department']);
            $table->dropColumn('department');
            $table->dropIndex(['is_active']);
            $table->index(['is_active', 'joining_date']);
            $table->index('department_id');
        });

        Schema::table('employees', function (Blueprint $table) {
            $table->foreignId('department_id')->nullable(false)->change();
        });
    }

    public function down(): void
    {
        Schema::table('employees', function (Blueprint $table) {
            $table->string('department', 80)->nullable()->after('designation');
        });

        DB::table('employees')->update([
            'department' => DB::table('departments')
                ->select('name')
                ->whereColumn('departments.id', 'employees.department_id')
                ->limit(1),
        ]);

        Schema::table('employees', function (Blueprint $table) {
            $table->dropForeign(['department_id']);
            $table->dropIndex(['department_id']);
            $table->dropColumn('department_id');
            $table->dropIndex(['is_active', 'joining_date']);
            $table->index('is_active');
            $table->index('department');
        });

        Schema::dropIfExists('departments');
    }
};
