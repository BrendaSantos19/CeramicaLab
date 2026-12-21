<?php

return [
    'driver' => env('UPLOAD_DRIVER', 'local'),
    'ca' => env('AZURE_BLOB_CA', true),
    'account' => env('AZURE_BLOB_ACCOUNT'),
    'container' => env('AZURE_BLOB_CONTAINER'),
    'sas' => env('AZURE_BLOB_SAS'),
];
