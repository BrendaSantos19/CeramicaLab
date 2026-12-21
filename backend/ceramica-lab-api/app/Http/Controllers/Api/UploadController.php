<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Post;
use App\Models\Produto;
use App\Models\Upload;
use App\Services\ImagemStorage;
use Illuminate\Http\Request;
use Illuminate\Support\Str;
use Throwable;

class UploadController extends Controller
{
    public function store(Request $request, ImagemStorage $storage)
    {
        $dados = $request->validate([
            'tipo_upload' => 'required|string|in:perfil,etapa,publicacao,produto',
            'imagem' => 'required|file|image|mimes:jpeg,jpg,png,webp|max:2048|dimensions:max_width=8192,max_height=8192',
        ]);
        $file = $dados['imagem'];
        $driver = config('uploads.driver');
        abort_unless(in_array($driver, ['local', 'azure'], true), 503);
        $path = $driver.'/'.$request->user()->id.'/'.Str::uuid().'.'.$file->extension();
        $mime = $file->getMimeType();
        $storage->guardar($path, $file->get(), $mime);

        try {
            $upload = Upload::create([
                'tipo_upload' => $dados['tipo_upload'],
                'caminho' => $path,
                'mime_type' => $mime,
                'tamanho_bytes' => $file->getSize(),
                'data_upload' => now(),
            ]);
        } catch (Throwable $e) {
            $storage->remover($path);
            throw $e;
        }

        return response()->json(['data' => $upload], 201);
    }

    public function show(Request $request, int $id, ImagemStorage $storage)
    {
        $upload = Upload::findOrFail($id);
        abort_unless($upload->pertenceA($request->user()->id), 404);

        return $this->imagem($upload, $storage);
    }

    public function publica(int $id, ImagemStorage $storage)
    {
        $upload = Upload::findOrFail($id);
        $visivel = match ($upload->tipo_upload) {
            'publicacao' => Post::where('upload_id', $id)->where('estado_moderacao', 'ativo')->exists(),
            'produto' => Produto::where('upload_id', $id)->where('estado_moderacao', 'ativo')
                ->where('estado', 'Disponivel')->exists(),
            default => false,
        };
        abort_unless($visivel, 404);

        return $this->imagem($upload, $storage);
    }

    private function imagem(Upload $upload, ImagemStorage $storage)
    {
        abort_unless(preg_match('~^(local|azure)/[1-9][0-9]*/[a-f0-9-]{36}\.(jpg|jpeg|png|webp)$~D', $upload->caminho)
            && in_array($upload->mime_type, ['image/jpeg', 'image/png', 'image/webp'], true), 404);

        return response($storage->ler($upload->caminho), 200, [
            'Content-Type' => $upload->mime_type,
            'X-Content-Type-Options' => 'nosniff',
            'Cache-Control' => 'private, no-store',
        ]);
    }
}
