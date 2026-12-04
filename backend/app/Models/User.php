<?php

namespace App\Models;

// use Illuminate\Contracts\Auth\MustVerifyEmail;
use Database\Factories\UserFactory;
use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Attributes\Hidden;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Database\Eloquent\Relations\HasOne;
use Illuminate\Foundation\Auth\User as Authenticatable;
use Illuminate\Notifications\Notifiable;
use Laravel\Sanctum\HasApiTokens;

#[Fillable(['name', 'email', 'password'])]
#[Hidden(['password', 'remember_token'])]

class User extends Authenticatable
{
    /** @use HasFactory<UserFactory> */
    use HasFactory, Notifiable, HasApiTokens;

    protected $appends = ['avatar_url'];

    /**
     * Get the absolute URL to the user's avatar.
     */
    public function getAvatarUrlAttribute(): ?string
    {
        return $this->avatar ? url('storage/' . $this->avatar) : null;
    }

    /**
     * Get the user's saving streak, resetting it dynamically to 0 if it's broken.
     */
    public function getSavingStreakAttribute($value): int
    {
        if ($this->last_saving_date) {
            $today = \Carbon\Carbon::today();
            $lastDate = \Carbon\Carbon::parse($this->last_saving_date)->startOfDay();
            $diff = (int) $lastDate->diffInDays($today, false);
            if ($diff > 1 || $diff < 0) {
                return 0;
            }
        }
        return (int) $value;
    }

    /**
     * Update the user's saving streak on a deposit.
     */
    public function updateStreak(): void
    {
        $todayCarbon = \Carbon\Carbon::today();
        $today = $todayCarbon->format('Y-m-d');
        $lastDate = $this->last_saving_date;
        $currentStreak = $this->saving_streak; // Uses accessor which handles auto-reset dynamically
        $newStreak = 1;

        if ($lastDate) {
            $diff = (int) \Carbon\Carbon::parse($lastDate)->startOfDay()->diffInDays($todayCarbon, false);
            if ($diff === 0) {
                $newStreak = $currentStreak ?: 1;
            } elseif ($diff === 1) {
                $newStreak = $currentStreak + 1;
            } else {
                $newStreak = 1;
            }
        }

        $this->last_saving_date = $today;
        $this->saving_streak = $newStreak;
        $this->save();
    }

    public function transactions(): HasMany
    {
        return $this->hasMany(Transaction::class);
    }

    public function categories(): HasMany
    {
        return $this->hasMany(Category::class);
    }

    public function savingGoals(): HasMany
    {
        return $this->hasMany(SavingGoal::class);
    }

    public function setting(): HasOne
    {
        return $this->hasOne(Setting::class);
    }

    /**
     * Get the attributes that should be cast.
     *
     * @return array<string, string>
     */
    protected function casts(): array
    {
        return [
            'email_verified_at' => 'datetime',
            'password' => 'hashed',
        ];
    }
}
