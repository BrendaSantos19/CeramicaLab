<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Modelo;

class ModeloController extends Controller
{
    public function index()
    {
        $query = Modelo::with(['nivel', 'tema']);

        if (request()->filled('tema')) {
            $query->where('tema_id', request('tema'));
        }

        if (request()->filled('nivel')) {
            $query->where('nivel_id', request('nivel'));
        }

        if (request()->filled('pesquisa')) {
            $query->where('titulo', 'like', '%' . request('pesquisa') . '%');
        }

        return response()->json(
            $query->paginate(10)
        );
    }

    public function show($id)
    {
        return response()->json(
            Modelo::with(['nivel', 'tema'])->findOrFail($id)
        );
    }
}