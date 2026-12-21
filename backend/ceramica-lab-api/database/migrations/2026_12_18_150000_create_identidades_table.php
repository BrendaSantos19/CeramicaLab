<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration {
    public function up(): void
    {
        Schema::create('identidades', function (Blueprint $table) {
            $table->string('chave', 64)->primary();
            $table->string('provedor', 12);
            $table->integer('utilizador_id');
            $table->foreign('utilizador_id')->references('id')->on('utilizador')->cascadeOnDelete();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('identidades');
    }
};