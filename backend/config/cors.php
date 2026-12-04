<?php

$isProduction = env('APP_ENV', 'production') === 'production';

$defaultOrigins = array_filter([
    env('FRONTEND_URL'),
    'capacitor://localhost',
]);

if (!$isProduction) {
    $defaultOrigins = array_merge($defaultOrigins, [
        'http://localhost:5173',
        'http://localhost:5174',
        'http://localhost:3000',
        'http://localhost',
        'http://127.0.0.1:5173',
        'http://127.0.0.1:3000',
    ]);
}

return [
    'paths' => ['api/*'],
    'allowed_methods' => ['GET', 'POST', 'PUT', 'PATCH', 'DELETE', 'OPTIONS'],
    'allowed_origins' => array_values(array_unique($defaultOrigins)),
    'allowed_origins_patterns' => $isProduction
        ? []
        : [
            '#^http://localhost(:\d+)?$#',
            '#^http://127\.0\.0\.1(:\d+)?$#',
        ],
    'allowed_headers' => ['Authorization', 'Content-Type', 'Accept', 'X-Requested-With'],
    'exposed_headers' => [],
    'max_age' => 3600,
    'supports_credentials' => false,
];
