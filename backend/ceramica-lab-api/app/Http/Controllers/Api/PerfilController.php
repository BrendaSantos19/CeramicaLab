<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Utilizador;

class PerfilController extends Controller
{
    public function show($id)
    {
        return response()->json(
            Utilizador::with('nivel')
                ->findOrFail($id)
        );
    }
}