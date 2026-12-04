% ============================================================
% main.pl - Ponto de entrada do Detetive de Erros Python
% ============================================================
% Carrega todos os modulos e oferece tres atalhos:
%
%   ?- main.     menu interativo (interface.pl)
%   ?- demo.     roda 4 casos prontos, sem digitar nada: DCG -> diagnostico
%                (abducao) -> explicacao em portugues (arvore de prova)
%   ?- testes.   roda os testes integrados (testes.pl)
%
% Uso:  swipl main.pl
%
% Fluxo de dados (um modulo alimenta o proximo):
%   dcg.pl        tokens da mensagem de erro  ->  Erro
%   interface.pl  perguntas ao usuario        ->  Estado
%   regras.pl     Erro + Estado + base.pl     ->  causas possiveis e suposicoes pendentes
%   meta.pl       prova(Objetivo, Arvore)     ->  arvore de prova
%   abducao.pl    escolhe a causa de menor custo (navalha de Occam)
%   explicacao.pl arvore de prova             ->  texto em portugues
% ============================================================

:- ensure_loaded('base.pl').
:- ensure_loaded('dcg.pl').
:- ensure_loaded('regras.pl').
:- ensure_loaded('meta.pl').
:- ensure_loaded('explicacao.pl').
:- ensure_loaded('abducao.pl').
:- ensure_loaded('interface.pl').

% ---------- Atalhos ----------

% main: menu interativo
main :-
    iniciar.

% testes: carrega testes.pl so quando pedido (ele recarrega os outros modulos)
testes :-
    ensure_loaded('testes.pl'),
    rodar_testes.

ajuda :-
    nl,
    writeln('DETETIVE DE ERROS PYTHON - comandos:'),
    writeln('  ?- main.     menu interativo (responda terminando com ponto final)'),
    writeln('  ?- demo.     4 casos prontos, com explicacao completa'),
    writeln('  ?- testes.   testes integrados'),
    writeln('  ?- ajuda.    mostra esta lista'),
    nl.

:- initialization(ajuda).

% ---------- Demonstracao sem digitar nada ----------

% caso_demo(+Titulo, +TokensDaMensagem, +Estado)
caso_demo('TypeError: int + str (causa unica)',
          [typeerror, ':', unsupported, operand, type, s, for, '+', ':', int, and, str],
          [var(x, int), var(y, str), linha(3)]).
caso_demo('NameError: nome nunca definido',
          [nameerror, ':', name, total, is, not, defined],
          [definida_antes(total, nao), linha(7)]).
caso_demo('KeyError: chave ausente no dicionario',
          [keyerror, ':', nome],
          [dict_tem_chave(nome, nao), linha(5)]).
caso_demo('TypeError: NoneType + int (duas causas empatam)',
          [typeerror, ':', unsupported, operand, type, s, for, '+', ':', nonetype, and, int],
          [var(a, nonetype), var(b, int), linha(2)]).

demo :-
    forall(caso_demo(Titulo, Tokens, Estado),
           (   nl,
               writeln('#####################################################'),
               format('# ~w~n', [Titulo]),
               writeln('#####################################################'),
               (   demo_caso(Tokens, Estado)
               ->  true
               ;   writeln('FALHOU: nao foi possivel concluir este caso.')
               )
           )).

demo_caso(Tokens, Estado) :-
    (   interpretar(Tokens, Erro)
    ->  demo_caso(Erro, Estado, Tokens)
    ;   format('Pulado: a DCG ainda nao reconhece esta mensagem (~w).~n', [Tokens])
    ).

demo_caso(Erro, Estado, _) :-
    format('Mensagem interpretada pela DCG: ~w~n', [Erro]),
    format('Estado informado:               ~w~n~n', [Estado]),
    writeln('=== DIAGNOSTICO (abducao) ==='),
    diagnosticar(Erro, Estado, Resultado),
    mostrar_resultado(Resultado),
    explicar_resultado(Erro, Estado, Resultado).

% interpretar(+Tokens, -Erro): usa a DCG (erro//3 para TypeError, erro//2 para os outros)
interpretar(Tokens, erro(Tipo, Op, Tipos)) :-
    phrase(erro(Tipo, Op, Tipos), Tokens), !.
interpretar(Tokens, erro(Tipo, Dado)) :-
    phrase(erro(Tipo, Dado), Tokens), !.

% explicar_resultado(+Erro, +Estado, +Resultado)
% Explica em portugues a melhor hipotese (a primeira, em caso de empate).
explicar_resultado(_, _, sem_diagnostico) :- !.
explicar_resultado(Erro, Estado, unico(Melhor, _)) :- !,
    explicar_hipotese(Erro, Estado, Melhor, Texto),
    writeln(Texto).
explicar_resultado(Erro, Estado, ambiguo([Primeira|_], _)) :-
    nl,
    writeln('(Empate: explicando a primeira das causas empatadas.)'),
    explicar_hipotese(Erro, Estado, Primeira, Texto),
    writeln(Texto).
