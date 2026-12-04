<?php

namespace Tests\Feature;

use App\Models\Category;
use App\Models\SavingGoal;
use App\Models\Transaction;
use App\Models\User;
use Carbon\Carbon;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Tests\TestCase;

class MoneyTrackApiTest extends TestCase
{
    use RefreshDatabase;

    protected function tearDown(): void
    {
        Carbon::setTestNow();
        parent::tearDown();
    }

    public function test_saving_streak_increments_across_consecutive_days_and_resets_when_missed(): void
    {
        $user = User::factory()->create();
        $goal = SavingGoal::create([
            'user_id' => $user->id,
            'nama_goal' => 'Laptop Baru',
            'target_nominal' => 5000000,
            'terkumpul_nominal' => 0,
            'target_tanggal' => '2026-12-31',
            'status' => 'active',
        ]);

        // Day 1 deposit -> streak 1
        Carbon::setTestNow(Carbon::create(2026, 6, 10, 10, 0, 0, 'Asia/Jakarta'));
        $this->actingAs($user, 'sanctum')
            ->postJson("/api/saving-goals/{$goal->id}/add-funds", ['nominal' => 50000])
            ->assertOk();
        $this->assertSame(1, $user->fresh()->saving_streak);

        // Second deposit on Day 1 -> stays 1
        $this->actingAs($user->fresh(), 'sanctum')
            ->postJson("/api/saving-goals/{$goal->id}/add-funds", ['nominal' => 25000])
            ->assertOk();
        $this->assertSame(1, $user->fresh()->saving_streak);

        // Day 2 deposit -> increments to 2
        Carbon::setTestNow(Carbon::create(2026, 6, 11, 9, 0, 0, 'Asia/Jakarta'));
        $this->actingAs($user->fresh(), 'sanctum')
            ->postJson("/api/saving-goals/{$goal->id}/add-funds", ['nominal' => 50000])
            ->assertOk();
        $this->assertSame(2, $user->fresh()->saving_streak);

        // Day 3 deposit -> increments to 3
        Carbon::setTestNow(Carbon::create(2026, 6, 12, 8, 0, 0, 'Asia/Jakarta'));
        $this->actingAs($user->fresh(), 'sanctum')
            ->postJson("/api/saving-goals/{$goal->id}/add-funds", ['nominal' => 50000])
            ->assertOk();
        $this->assertSame(3, $user->fresh()->saving_streak);

        // Skip Day 4, check on Day 5 -> accessor returns 0
        Carbon::setTestNow(Carbon::create(2026, 6, 14, 8, 0, 0, 'Asia/Jakarta'));
        $this->assertSame(0, $user->fresh()->saving_streak);

        // Deposit on Day 5 -> resets cleanly to 1
        $this->actingAs($user->fresh(), 'sanctum')
            ->postJson("/api/saving-goals/{$goal->id}/add-funds", ['nominal' => 50000])
            ->assertOk();
        $this->assertSame(1, $user->fresh()->saving_streak);
    }

    public function test_withdraw_funds_rejects_over_withdrawal_and_prevents_phantom_income(): void
    {
        $user = User::factory()->create();
        $goal = SavingGoal::create([
            'user_id' => $user->id,
            'nama_goal' => 'Dana Darurat',
            'target_nominal' => 1000000,
            'terkumpul_nominal' => 100000,
            'target_tanggal' => '2026-12-31',
            'status' => 'active',
        ]);

        // Over-withdrawal must fail with 422 and create NO income transaction
        $this->actingAs($user, 'sanctum')
            ->postJson("/api/saving-goals/{$goal->id}/withdraw-funds", ['nominal' => 500000])
            ->assertStatus(422)
            ->assertJsonValidationErrors(['nominal']);

        $this->assertEquals(100000, (float) $goal->fresh()->terkumpul_nominal);
        $this->assertSame(0, Transaction::where('user_id', $user->id)->count());

        // Valid withdrawal succeeds and records exact income amount
        $this->actingAs($user, 'sanctum')
            ->postJson("/api/saving-goals/{$goal->id}/withdraw-funds", ['nominal' => 40000])
            ->assertOk();

        $this->assertEquals(60000, (float) $goal->fresh()->terkumpul_nominal);
        $this->assertDatabaseHas('transactions', [
            'user_id' => $user->id,
            'tipe' => 'income',
            'nominal' => 40000,
        ]);
    }

    public function test_transaction_rejects_other_users_private_category_idor(): void
    {
        $attacker = User::factory()->create();
        $victim = User::factory()->create();

        $victimCategory = Category::create([
            'user_id' => $victim->id,
            'nama_kategori' => 'Rahasia Korban',
            'color' => '#ff0000',
        ]);

        $defaultCategory = Category::create([
            'user_id' => null,
            'nama_kategori' => 'Makanan',
            'color' => '#00ff00',
        ]);

        // Attacker cannot attach victim's private category
        $this->actingAs($attacker, 'sanctum')
            ->postJson('/api/transactions', [
                'category_id' => $victimCategory->id,
                'tanggal' => '2026-06-19',
                'nominal' => 25000,
                'tipe' => 'expense',
            ])
            ->assertStatus(422)
            ->assertJsonValidationErrors(['category_id']);

        // Attacker CAN attach shared default category, and tanggal serializes as Y-m-d (no UTC shift)
        $response = $this->actingAs($attacker, 'sanctum')
            ->postJson('/api/transactions', [
                'category_id' => $defaultCategory->id,
                'tanggal' => '2026-06-19',
                'nominal' => 25000,
                'tipe' => 'expense',
            ])
            ->assertCreated();

        $this->assertSame('2026-06-19', $response->json('tanggal'));
    }

    public function test_dashboard_handles_month_boundaries_and_march_31_without_overflow(): void
    {
        $user = User::factory()->create();
        $category = Category::create([
            'user_id' => null,
            'nama_kategori' => 'Makanan',
            'color' => '#6366f1',
        ]);

        // Test on March 31 (classic Carbon subMonth() overflow edge case)
        Carbon::setTestNow(Carbon::create(2026, 3, 31, 14, 0, 0, 'Asia/Jakarta'));

        // Transaction on Feb 15 (last month)
        Transaction::create([
            'user_id' => $user->id,
            'category_id' => $category->id,
            'tanggal' => '2026-02-15',
            'nominal' => 100000,
            'tipe' => 'expense',
            'metode_input' => 'manual',
        ]);

        // Transaction on March 1 (first day of current month - previously dropped on SQLite)
        Transaction::create([
            'user_id' => $user->id,
            'category_id' => $category->id,
            'tanggal' => '2026-03-01',
            'nominal' => 150000,
            'tipe' => 'expense',
            'metode_input' => 'manual',
        ]);

        $response = $this->actingAs($user, 'sanctum')
            ->getJson('/api/dashboard?trend=monthly')
            ->assertOk();

        // March expense should include March 1st (150,000), and MoM trend vs Feb (100,000) should be +50.0%
        $this->assertEquals(150000.0, $response->json('current_month_expense'));
        $this->assertEquals(50.0, $response->json('expense_trend'));
        $this->assertCount(6, $response->json('spending_trend'));
        // Verify February is present in monthly trend (not skipped due to March 31 overflow)
        $months = collect($response->json('spending_trend'))->pluck('date')->all();
        $this->assertContains('Februari', $months);
    }

    public function test_multi_device_login_coexists_and_password_change_revokes_other_tokens(): void
    {
        $user = User::factory()->create([
            'password' => Hash::make('secret123'),
        ]);

        $webToken = $this->postJson('/api/login', [
            'email' => $user->email,
            'password' => 'secret123',
        ])->assertOk()->json('token');

        $mobileToken = $this->postJson('/api/login', [
            'email' => $user->email,
            'password' => 'secret123',
        ])->assertOk()->json('token');

        // Both tokens remain valid simultaneously
        $this->withToken($webToken)->getJson('/api/user')->assertOk();
        $this->withToken($mobileToken)->getJson('/api/user')->assertOk();

        // Changing password from web revokes mobile token
        $this->withToken($webToken)->putJson('/api/profile/password', [
            'current_password' => 'secret123',
            'password' => 'newsecret123',
            'password_confirmation' => 'newsecret123',
        ])->assertOk();

        $this->assertSame(1, $user->fresh()->tokens()->count());
    }

    public function test_nullable_fields_on_settings_and_categories_do_not_trigger_sql_500(): void
    {
        $user = User::factory()->create();

        $this->actingAs($user, 'sanctum')
            ->putJson('/api/settings', [
                'parent_name' => 'Ayah',
                'monthly_budget' => null,
            ])
            ->assertOk();

        $this->actingAs($user, 'sanctum')
            ->postJson('/api/categories', [
                'nama_kategori' => 'Hobi',
                'color' => null,
            ])
            ->assertCreated();

        $list = $this->actingAs($user, 'sanctum')
            ->getJson('/api/categories')
            ->assertOk()
            ->json();

        $this->assertArrayHasKey('is_default', $list[0]);
    }

    public function test_dashboard_executes_consolidated_query_count(): void
    {
        $user = User::factory()->create();
        $category = Category::create([
            'user_id' => null,
            'nama_kategori' => 'Makanan',
            'color' => '#6366f1',
        ]);

        Transaction::create([
            'user_id' => $user->id,
            'category_id' => $category->id,
            'tanggal' => now()->format('Y-m-d'),
            'nominal' => 50000,
            'tipe' => 'expense',
            'metode_input' => 'manual',
        ]);

        foreach (['daily', 'weekly', 'monthly'] as $trend) {
            DB::flushQueryLog();
            DB::enableQueryLog();

            $this->actingAs($user, 'sanctum')
                ->getJson("/api/dashboard?trend={$trend}")
                ->assertOk();

            $queryCount = count(DB::getQueryLog());
            DB::disableQueryLog();

            $this->assertLessThanOrEqual(8, $queryCount, "Dashboard ({$trend}) executed {$queryCount} queries, expected <= 8.");
        }
    }

    public function test_sanctum_token_expiration_is_enforced(): void
    {
        $expiration = config('sanctum.expiration');
        $this->assertIsInt($expiration);
        $this->assertGreaterThan(0, $expiration);

        $user = User::factory()->create();
        Carbon::setTestNow(Carbon::create(2026, 6, 1, 10, 0, 0, 'Asia/Jakarta'));
        $token = $user->createToken('auth-token')->plainTextToken;

        $this->withToken($token)->getJson('/api/user')->assertOk();

        // Advance past token expiration -> Sanctum must reject with 401
        Carbon::setTestNow(Carbon::create(2026, 6, 1, 10, 0, 0, 'Asia/Jakarta')->addMinutes($expiration + 5));
        $this->app['auth']->forgetGuards();
        $this->withToken($token)->getJson('/api/user')->assertUnauthorized();
    }

    public function test_saving_goal_update_cannot_forge_terkumpul_nominal_or_status(): void
    {
        $user = User::factory()->create();
        $goal = SavingGoal::create([
            'user_id' => $user->id,
            'nama_goal' => 'Dana Buku',
            'target_nominal' => 500000,
            'terkumpul_nominal' => 10000,
            'target_tanggal' => '2026-12-31',
            'status' => 'active',
        ]);

        // Attempt to tamper with terkumpul_nominal & status via PUT
        $this->actingAs($user, 'sanctum')
            ->putJson("/api/saving-goals/{$goal->id}", [
                'nama_goal' => 'Dana Buku Kuliah',
                'target_nominal' => 500000,
                'terkumpul_nominal' => 9999999,
                'status' => 'achieved',
                'target_tanggal' => '2026-12-31',
            ])
            ->assertOk();

        $fresh = $goal->fresh();
        $this->assertSame('Dana Buku Kuliah', $fresh->nama_goal);
        $this->assertEquals(10000.0, (float) $fresh->terkumpul_nominal);
        $this->assertSame('active', $fresh->status);
    }

    public function test_transaction_query_validation_and_user_mass_assignment_protection(): void
    {
        $user = User::factory()->create();

        // Array query parameter must return 422 instead of 500
        $this->actingAs($user, 'sanctum')
            ->getJson('/api/transactions?search[]=invalid')
            ->assertStatus(422);

        // Protected attributes cannot be mass-assigned on User
        $user->fill([
            'saving_streak' => 999,
            'last_saving_date' => '2099-01-01',
            'avatar' => '../../etc/passwd',
        ]);
        $this->assertSame(0, $user->saving_streak);
        $this->assertNull($user->avatar);
    }
}
