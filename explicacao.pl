:- consult('base.pl').

% ============================================================
% explicacao.pl — Gerador de explicacoes em portugues
% ============================================================
% Consome a arvore de prova do meta.pl no formato:
%   no(Objetivo, Regra, Filhos)
% onde Regra e uma das etiquetas:
%   fato     — provado por fato
%   builtin  — provado por builtin (member, ==, etc.)
%   negacao  — provado por \+ G
%   teste    — provado por \+ \+ G (filho unico = prova de G)
%   (H :- B) — provado por clausula

% ---------- Ponto de entrada ----------
explicar(Arvore, Texto) :-
    explicar_no(Arvore, 0, Texto).

% explicar_diagnostico(+ArvoreCausa, +ArvoreSuposicoes, -Texto)
% Combina as duas arvores numa explicacao unica.
explicar_diagnostico(ArvoreCausa, ArvoreSuposicoes, Texto) :-
    explicar(ArvoreCausa, TextoCausa),
    explicar(ArvoreSuposicoes, TextoSuposicoes),
    format(atom(Texto),
           '~n=== DIAGNOSTICO ===~n~w~n~n=== SUPOSICOES ===~n~w~n',
           [TextoCausa, TextoSuposicoes]).

% ---------- Walk recursivo ----------
explicar_no(no(Objetivo, Regra, Filhos), Prof, Texto) :-
    indentar(Prof, Ind),
    formatar_regra(Objetivo, Regra, TextoNo),
    explicar_filhos(Filhos, Prof, TextoFilhos),
    format(atom(Texto), '~w~w~w', [Ind, TextoNo, TextoFilhos]).

explicar_filhos([], _, '').
explicar_filhos([H|T], Prof, Texto) :-
    Prof1 is Prof + 1,
    explicar_no(H, Prof1, TextoH),
    explicar_filhos(T, Prof, TextoT),
    format(atom(Texto), '~n~w~w', [TextoH, TextoT]).

% ---------- Templates por tipo de regra ----------
formatar_regra(Objetivo, fato, Texto) :-
    format(atom(Texto), '~w [fato]', [Objetivo]).

formatar_regra(Objetivo, builtin, Texto) :-
    format(atom(Texto), '~w [verificado automaticamente]', [Objetivo]).

formatar_regra(\+ G, negacao, Texto) :-
    !,
    format(atom(Texto), 'NAO ocorre: ~w', [G]).
formatar_regra(G, negacao, Texto) :-
    format(atom(Texto), 'NAO ocorre: ~w', [G]).

formatar_regra(Objetivo, teste, Texto) :-
    format(atom(Texto), '~w [confirmado porque:]', [Objetivo]).

formatar_regra(Objetivo, (H :- _), Texto) :-
    extrair_nome_predicado(H, Nome),
    format(atom(Texto), '~w [regra ~w]', [Objetivo, Nome]).

% ---------- Helpers ----------
% Indentacao: N niveis de 2 espacos
indentar(0, '') :- !.
indentar(N, Texto) :-
    N > 0,
    length(L, N),
    maplist(=( '  ' ), L),
    atomic_list_concat(L, '', Texto).

% Extrai o nome do predicado da cabeca H de (H :- B)
extrair_nome_predicado(Termo, Nome) :-
    Termo =.. [Nome|_].

% ---------- Mock para testar antes do meta.pl ----------
% Arvore inventada simulando o que o meta.pl vai produzir para:
%   TypeError com x:int, y:str → causa str_nao_convertida
mock_type_error(Arvore) :-
    Arvore = no(
        causa_possivel(erro(type_error, op(+), tipos(int, str)), _, str_nao_convertida),
        (causa_possivel(_,_,_) :- true),
        [
            no(tipo_do_erro(_, type_error), fato, []),
            no(causa(type_error, str_nao_convertida, [valor_veio_de_texto], 1), fato, []),
            no(sem_contradicao([valor_veio_de_texto], _, _), (sem_contradicao(_,_,_) :- true),
                [
                    no(\+ contradita(valor_veio_de_texto, _, _), negacao, [])
                ])
        ]).

teste_mock :-
    mock_type_error(Arvore),
    explicar(Arvore, Texto),
    writeln(Texto),
    nl.