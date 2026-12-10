<?php

namespace App\Providers;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Support\ServiceProvider;

class AppServiceProvider extends ServiceProvider
{
    /**
     * Register any application services.
     */
    public function register(): void
    {
        //
    }

    /**
     * Bootstrap any application services.
     */
    public function boot(): void
    {
        // SPEC §7a. Outside production, Eloquent throws instead of silently:
        //  - lazy loading a relation (the N+1 query problem),
        //  - reading an attribute that was not selected,
        //  - dropping an attribute that is not $fillable.
        // In production it stays lenient so a missed case degrades, not crashes.
        Model::shouldBeStrict(! $this->app->isProduction());
    }
}
