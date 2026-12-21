<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Modelo;

class ModeloController extends Controller
{
    public function porTema()
    {
        return response()->json(\App\Models\Tema::select('id', 'nome')
            ->withCount(['modelos as total_modelos'])->withCasts(['total_modelos' => 'integer'])->orderBy('nome')->get());
    }

    public function index()
    {
        request()->validate([
            'tema' => 'sometimes|integer|between:1,2147483647',
            'nivel' => 'sometimes|integer|between:1,2147483647',
            'pesquisa' => 'sometimes|string|max:150',
            'page' => 'sometimes|integer|between:1,2147483647',
        ]);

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
            $query->orderBy('id')->paginate(10)->withQueryString()
        );
    }

    public function show($id)
    {
        return response()->json(
            Modelo::with(['nivel', 'tema'])->findOrFail($id)
        );
    }
}