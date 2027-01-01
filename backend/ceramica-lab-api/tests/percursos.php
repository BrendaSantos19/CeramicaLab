<?php
// Executar com php tests/percursos.php. Apenas SQLite em memória.
use App\Http\Controllers\Api\{SubmissaoController,SubmissaoEtapaController,PostController,SeguirController};
use App\Http\Requests\{CriarSubmissaoRequest,CriarEtapaRequest};
use App\Models\Utilizador;
use App\Services\{AvaliacaoService,GamificacaoService};
use Illuminate\Support\Facades\DB;
use Illuminate\Http\Request;
use Symfony\Component\HttpKernel\Exception\HttpException;

require __DIR__.'/../vendor/autoload.php';
$app = require __DIR__.'/../bootstrap/app.php';
$app->make(Illuminate\Contracts\Console\Kernel::class)->bootstrap();
config(['database.default'=>'teste_local','database.connections'=>['teste_local'=>['driver'=>'sqlite','database'=>':memory:','prefix'=>'']]]);
$db = DB::connection('teste_local');
if ($db->getDriverName()!=='sqlite'||$db->getDatabaseName()!==':memory:') throw new RuntimeException('Teste isolado obrigatório');
foreach([
'nivel'=>'ordem integer',
'utilizador'=>'nivel_id integer default 8,nome text,perfil text, estado_conta text, pontuacao_total integer',
'utilizador_submissao'=>'utilizador_id integer, modelo_id integer, estado_geral text,pontuacao_final integer,percentagem_conclusao real,data_submissao text',
'modelo'=>'nivel_id integer default 8,pontuacao_maxima integer',
'chat_conversa'=>'utilizador_id integer, submissao_id integer,data_criacao text',
'submissao_etapa'=>'submissao_id integer, upload_id integer, tipo_etapa text, feedback text,pontos integer,data_avaliacao text',
'comentario'=>'utilizador_id integer, post_id integer, texto text, estado_moderacao text,data_criacao text',
'gosto'=>'utilizador_id integer, post_id integer,data_criacao text',
'upload'=>'tipo_upload text, caminho text, mime_type text',
'post'=>'data_criacao text,legenda text, utilizador_id integer, estado_moderacao text, upload_id integer',
'notificacao'=>'remetente_id integer,utilizador_id integer,tipo text,mensagem text,lida integer,data_criacao text',
'seguir'=>'seguidor_id integer,seguido_id integer',
] as $t=>$cols)$db->statement("CREATE TABLE $t (id INTEGER PRIMARY KEY, $cols)");
function verificar($ok,$msg){if(!$ok)throw new RuntimeException($msg);}
foreach([1,2,3] as $id)DB::table('utilizador')->insert(['id'=>$id,'perfil'=>$id===3?'administrador':'artista','estado_conta'=>'ativo','pontuacao_total'=>72]);
DB::table('nivel')->insert([['id'=>8,'ordem'=>1],['id'=>4,'ordem'=>2]]);
DB::table('modelo')->insert(['id'=>2,'pontuacao_maxima'=>90]);
DB::table('modelo')->insert(['id'=>3,'nivel_id'=>4,'pontuacao_maxima'=>120]);
DB::table('modelo')->insert(['id'=>1,'pontuacao_maxima'=>90]);
function pedido($req,$id,$dados){
 $req->replace($dados);
 $req->setUserResolver(fn()=>Utilizador::findOrFail($id));
 return $req;
}
function abrir($autor=1,$modelo=1){
 $req=new class extends CriarSubmissaoRequest{public function validated($key=null,$default=null){return $this->all();}};
 return (new SubmissaoController)->store(pedido($req,$autor,['utilizador_id'=>$autor,'modelo_id'=>$modelo]))->getData(true);
}
try{abrir(1,3);throw new RuntimeException('Nível superior');}catch(HttpException $e){verificar($e->getStatusCode()===403,'Bloqueio');}
verificar(DB::table('utilizador_submissao')->count()===0,'Sem criação indevida');
DB::table('utilizador')->where('id',3)->update(['nivel_id'=>4]);
$alta=abrir(3,3);
abrir(3,1);
DB::table('utilizador')->where('id',3)->update(['nivel_id'=>8]);
try{abrir(3,3);throw new RuntimeException('Retoma indevida');}catch(HttpException $e){verificar($e->getStatusCode()===403,'Retoma bloqueada');}
DB::table('utilizador')->where('id',3)->update(['nivel_id'=>4]);
verificar(abrir(3,3)['data']['id']===$alta['data']['id'],'Progresso preservado');
$a=abrir();
$b=abrir();
verificar($a['conversa_id']===$b['conversa_id']&&$b['retomada']&&!$a['repeticao'],'Retoma');
verificar(abrir(2)['conversa_id']!==$a['conversa_id'],'Conta isolada');
verificar(abrir(1,2)['conversa_id']!==$a['conversa_id'],'Modelo isolado');
DB::table('utilizador_submissao')->where('id',$a['data']['id'])->update(['estado_geral'=>'Concluido','pontuacao_final'=>72,'percentagem_conclusao'=>100]);
$c=abrir();
verificar($c['repeticao']&&$c['conversa_id']===$a['conversa_id']&&$c['data']['id']!==$a['data']['id'],'Repetição');
foreach(AvaliacaoService::ETAPAS as $tipo){
 $req=new class extends CriarEtapaRequest{public function validated($key=null,$default=null){return $this->all();}};
 pedido($req,1,['submissao_id'=>$c['data']['id'],'tipo_etapa'=>$tipo,'upload_id'=>1]);
 $r=(new SubmissaoEtapaController)->store($req,new \Tests\AvaliacaoFixa,new GamificacaoService)->getData(true);
 verificar($r['data']['pontos']===0&&!empty($r['data']['feedback']),'Feedback sem pontos');
}
verificar($r['pontuacao_final']===0&&Utilizador::find(1)->pontuacao_total===72,'Total inalterado');
DB::table('post')->insert(['id'=>1,'utilizador_id'=>1,'estado_moderacao'=>'ativo','legenda'=>'Teste']);
$p=new PostController;
$p->editar(pedido(new Request,1,['legenda'=>'Nova']),1);
verificar(DB::table('post')->value('legenda')==='Nova','Edição');
try{$p->editar(pedido(new Request,2,['legenda'=>'Outra']),1);throw new RuntimeException('Edição indevida');}catch(Illuminate\Database\Eloquent\ModelNotFoundException $e){}
try{$p->reportar(pedido(new Request,1,['motivo'=>'Teste']),1);throw new RuntimeException('Denúncia própria');}catch(HttpException $e){verificar($e->getStatusCode()===403,'Autor');}
for($i=0;$i<2;$i++)$p->reportar(pedido(new Request,2,['motivo'=>'Teste']),1);
verificar(DB::table('notificacao')->count()===1&&DB::table('notificacao')->value('utilizador_id')===3,'Notificação');
DB::table('seguir')->insert(['seguidor_id'=>1,'seguido_id'=>2]);
verificar((new SeguirController)->index(pedido(new Request,1,[]))->getData(true)['seguidos']===[2],'Seguidos');
DB::table('utilizador')->where('id',1)->update(['nome'=>'Mário']);
$g=new App\Http\Controllers\Api\GostoController;
foreach([2,2,3] as $u)$g->store(pedido(new App\Http\Requests\CriarGostoRequest,$u,['post_id'=>1]));
$feed=fn($id)=>$p->comunidade(pedido(new Request,$id,[]))->getData(true)[0];
verificar($feed(2)['nome_autor']==='Mário'&&$feed(2)['total']===2&&$feed(2)['gostei']===true,'Feed');
foreach([2,2] as $u)$g->remover(pedido(new Request,$u,[]),1);
verificar(!$feed(2)['gostei']&&$feed(3)['gostei']&&$feed(2)['total']===1,'Remover apenas gosto próprio');
DB::table('comentario')->insert(['utilizador_id'=>1,'post_id'=>1,'texto'=>'Olá','estado_moderacao'=>'ativo']);
verificar((new App\Http\Controllers\Api\ComentarioController)->comunidade(1)->getData(true)[0]['nome_autor']==='Mário','Autor do comentário');
DB::table('upload')->insert(['id'=>7,'tipo_upload'=>'etapa','caminho'=>'uploads/etapas/finalizada1.jpg','mime_type'=>'image/jpeg']);
DB::table('post')->where('id',1)->update(['upload_id'=>7]);
$legado=$feed(2);
verificar($legado['upload_id']===null && $legado['legenda']==='Nova' && !isset($legado['upload']),'Ocultar referência privada');
verificar(DB::table('post')->value('upload_id')===7,'Preservar associação original');
$controlador=new App\Http\Controllers\Api\UploadController;
$memoria=new class extends App\Services\ImagemStorage {
    public function ler(string $path): string { return 'foto de teste'; }
};
try{$controlador->publica(7,$memoria);throw new RuntimeException('Fuga de etapa');}catch(HttpException $e){verificar($e->getStatusCode()===404,'Etapa privada');}
DB::table('upload')->where('id',7)->update(['tipo_upload'=>'publicacao']);
verificar($feed(2)['upload_id']===null,'Caminho antigo incompatível');
DB::table('upload')->where('id',7)->update(['caminho'=>'azure/1/01234567-1234-1234-1234-012345678901.jpg']);
verificar($feed(2)['upload_id']===7 && $controlador->publica(7,$memoria)->getContent()==='foto de teste','Fotografia pública válida');
echo "Percursos locais OK\n";
