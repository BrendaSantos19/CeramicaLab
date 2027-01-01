<?php

return [

    /*
    |--------------------------------------------------------------------------
    | Third Party Services
    |--------------------------------------------------------------------------
    |
    | This file is for storing the credentials for third party services such
    | as Resend, Postmark, AWS, and more. This file provides the de facto
    | location for this type of information, allowing packages to have
    | a conventional file to locate the various service credentials.
    |
    */

    'postmark' => [
        'key' => env('POSTMARK_API_KEY'),
    ],

    'resend' => [
        'key' => env('RESEND_API_KEY'),
    ],

    'ses' => [
        'key' => env('AWS_ACCESS_KEY_ID'),
        'secret' => env('AWS_SECRET_ACCESS_KEY'),
        'region' => env('AWS_DEFAULT_REGION', 'us-east-1'),
    ],

    'slack' => [
        'notifications' => [
            'bot_user_oauth_token' => env('SLACK_BOT_USER_OAUTH_TOKEN'),
            'channel' => env('SLACK_BOT_USER_DEFAULT_CHANNEL'),
        ],
    ],

    'azure_openai' => [
        'enabled' => env('AZURE_OPENAI_ENABLED', false),

        'endpoint' => env('AZURE_OPENAI_ENDPOINT'),

        'key' => env('AZURE_OPENAI_KEY'),

        'deployment' => env('AZURE_OPENAI_DEPLOYMENT'),

        'max_tokens' => (int) env(
            'AZURE_OPENAI_MAX_TOKENS', 500
        ),

        'timeout' => (int) env(
            'AZURE_OPENAI_TIMEOUT', 45
        ),

        'chat_daily_limit' => (int) env(
            'AZURE_OPENAI_CHAT_DAILY_LIMIT', 30
        ),

        'image_daily_limit' => (int) env(
            'AZURE_OPENAI_IMAGE_DAILY_LIMIT', 15
        ),

        'token_daily_limit' => (int) env('AZURE_OPENAI_TOKEN_DAILY_LIMIT', 100000),

        'global_daily_limit' => (int) env(
            'AZURE_OPENAI_GLOBAL_DAILY_LIMIT', 150
        ),
    ],

];
