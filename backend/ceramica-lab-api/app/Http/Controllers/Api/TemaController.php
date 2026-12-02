<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Tema;

class TemaController extends Controller
{
    public function index()
    {
        return response()->json(
            Tema::orderBy('nome')->get()
        );
    }
}
