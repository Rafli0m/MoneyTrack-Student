<?php

namespace App\Models;

// use Illuminate\Contracts\Auth\MustVerifyEmail;
use Database\Factories\UserFactory;
use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Attributes\Hidden;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Foundation\Auth\User as Authenticatable;
use Illuminate\Notifications\Notifiable;
use Laravel\Sanctum\HasApiTokens;

#[Fillable(['name', 'email', 'password', 'avatar', 'saving_streak', 'last_saving_date'])]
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
            $lastDate = \Carbon\Carbon::parse($this->last_saving_date);
            if ($today->diffInDays($lastDate, true) > 1) {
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
        $today = \Carbon\Carbon::today()->format('Y-m-d');
        $lastDate = $this->last_saving_date;
        $currentStreak = $this->saving_streak; // Uses accessor which handles auto-reset dynamically
        $newStreak = 1;

        if ($lastDate) {
            $diff = \Carbon\Carbon::parse($today)->diffInDays(\Carbon\Carbon::parse($lastDate), true);
            if ($diff === 0) {
                $newStreak = $currentStreak ?: 1;
            } elseif ($diff === 1) {
                $newStreak = $currentStreak + 1;
            } else {
                $newStreak = 1;
            }
        }

        $this->update([
            'last_saving_date' => $today,
            'saving_streak' => $newStreak,
        ]);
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
