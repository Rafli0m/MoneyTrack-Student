<?php

namespace Database\Seeders;

use App\Models\Category;
use App\Models\Setting;
use App\Models\User;
use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\Hash;

class DatabaseSeeder extends Seeder
{
    public function run(): void
    {
        // Create admin user
        $admin = User::create([
            'name' => 'Admin',
            'email' => 'admin@moneytrack.com',
            'password' => Hash::make('password'),
        ]);

        // Create default categories
        $categories = [
            ['nama_kategori' => 'Makanan', 'icon' => 'CoffeeOutlined', 'color' => '#f97316'],
            ['nama_kategori' => 'Transportasi', 'icon' => 'CarOutlined', 'color' => '#3b82f6'],
            ['nama_kategori' => 'Hiburan', 'icon' => 'PlayCircleOutlined', 'color' => '#a855f7'],
            ['nama_kategori' => 'Pendidikan', 'icon' => 'BookOutlined', 'color' => '#10b981'],
            ['nama_kategori' => 'Kesehatan', 'icon' => 'HeartOutlined', 'color' => '#ef4444'],
            ['nama_kategori' => 'Belanja', 'icon' => 'ShoppingCartOutlined', 'color' => '#f59e0b'],
            ['nama_kategori' => 'Tagihan', 'icon' => 'FileTextOutlined', 'color' => '#6366f1'],
            ['nama_kategori' => 'Lainnya', 'icon' => 'EllipsisOutlined', 'color' => '#6b7280'],
        ];

        foreach ($categories as $category) {
            Category::create($category);
        }

        // Create default settings for admin
        Setting::create([
            'user_id' => $admin->id,
            'parent_name' => 'Orang Tua',
            'parent_phone' => '',
            'parent_email' => '',
            'monthly_budget' => 2000000,
        ]);
    }
}
