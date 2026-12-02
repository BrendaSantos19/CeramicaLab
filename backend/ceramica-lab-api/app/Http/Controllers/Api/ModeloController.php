<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Modelo;

class ModeloController extends Controller
{
    public function index()
    {
        return response()->json(
            Modelo::with(['nivel', 'tema'])->get()
        );
    }

    public function show($id)
    {
        return response()->json(
            Modelo::with(['nivel', 'tema'])->findOrFail($id)
        );
    }
}