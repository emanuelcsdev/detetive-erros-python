:- consult('base.pl').

% ============================================================
% explicacao.pl — Gerador de explicacoes em portugues
% ============================================================
% Consome a arvore de prova do meta.pl no formato:
%   no(Objetivo, Regra, Filhos)
% onde Regra e uma das etiquetas:
%   fato     — provado por fato
%   builtin  — provado por builtin (member, ==, etc.)
%   negacao  — provado por \+ G (o \+ fica DENTRO do Objetivo)
%   teste    — provado por \+ \+ G (filho unico = prova de G)
%   (H :- B) — provado por clausula

% ---------- Ponto de entrada ----------
explicar(Arvore, Texto) :-
    explicar_no(Arvore, 0, Texto).

% ⬅️ MUDOU: explicar_diagnostico/3 agora recebe os formatos reais do meta.pl
%   diagnostico(Erro, Estado, Causa, Arvore)
%   prova(suposicoes_pendentes(Causa, Erro, Estado, Pendentes), Arvore)
explicar_diagnostico(diagnostico(Erro, _Estado, Causa, ArvoreCausa),
                     prova(suposicoes_pendentes(Causa, Erro, _Estado, Pendentes), ArvoreSuposicoes),
                     Texto) :-
    explicar(ArvoreCausa, TextoCausa),
    explicar(ArvoreSuposicoes, TextoSuposicoes),
    (   Pendentes == []
    ->  format(atom(TextoSup), 'Todas as suposicoes foram confirmadas.~n', [])
    ;   format(atom(TextoSup), 'Suposicoes assumidas (nao confirmadas): ~w~n', [Pendentes])
    ),
    format(atom(Texto),
           '~n=== DIAGNOSTICO ===~nCausa provavel: ~w~n~n~w~n~n=== JUSTIFICATIVA ===~n~w~n~n=== SUPOSICOES ===~n~w~w',
           [Causa, TextoCausa, TextoSuposicoes, TextoSup, '']).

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

% ⬅️ MUDOU: negacao agora distingue contradita de confirmada
%   \+ contradita(...) → "nao foi contradita (causa possivel)"
%   \+ confirmada(...) → "nao foi confirmada (precisa ser assumida)"
formatar_regra(\+ Interno, negacao, Texto) :-
    !,
    functor(Interno, NomePred, _),
    (   NomePred == contradita
    ->  format(atom(Texto), '~w NAO foi contradita (causa possivel)', [Interno])
    ;   NomePred == confirmada
    ->  format(atom(Texto), '~w NAO foi confirmada (precisa ser assumida)', [Interno])
    ;   format(atom(Texto), 'NAO ocorre: ~w', [Interno])
    ).
formatar_regra(G, negacao, Texto) :-
    format(atom(Texto), 'NAO ocorre: ~w', [G]).

% ⬅️ MUDOU: teste extrai confirmada(...) de \+ \+ confirmada(...)
formatar_regra(Objetivo, teste, Texto) :-
    extrair_confirmada(Objetivo, Conf),
    format(atom(Texto), '~w [confirmado porque:]', [Conf]).

% ⬅️ MUDOU: usa functor(H, Nome, _) diretamente
formatar_regra(Objetivo, (H :- _), Texto) :-
    functor(H, Nome, _),
    format(atom(Texto), '~w [regra ~w]', [Objetivo, Nome]).

% ---------- Helpers ----------
% Indentacao: N niveis de 2 espacos
indentar(0, '') :- !.
indentar(N, Texto) :-
    N > 0,
    length(L, N),
    maplist(=( '  ' ), L),
    atomic_list_concat(L, '', Texto).

% ⬅️ MUDOU: substitui extrair_nome_predicado/2 por extrair_confirmada/2
% Extrai confirmada(...) de \+ \+ confirmada(...)
extrair_confirmada(\+ \+ G, G) :- !.
extrair_confirmada(G, G).

% ---------- Mock para testar antes do meta.pl ----------
% Simula o formato real de diagnostico/4 e prova/2

% diagnostico(Erro, Estado, Causa, Arvore)
mock_diagnostico(diagnostico(
        erro(type_error, op(+), tipos(int, str)),
        [var(x,int), var(y,str), linha(3)],
        str_nao_convertida,
        no(
            causa_possivel(erro(type_error, op(+), tipos(int, str)), _, str_nao_convertida),
            (causa_possivel(_,_,_) :- true),
            [
                no(tipo_do_erro(_, type_error), fato, []),
                no(causa(type_error, str_nao_convertida, [valor_veio_de_texto], 1), fato, []),
                no(sem_contradicao([valor_veio_de_texto], _, _), (sem_contradicao(_,_,_) :- true),
                    [no(\+ contradita(valor_veio_de_texto, _, _), negacao, [])])
            ]))).

% prova(suposicoes_pendentes(Causa, Erro, Estado, Pendentes), Arvore)
mock_prova(prova(
        suposicoes_pendentes(str_nao_convertida,
                             erro(type_error, op(+), tipos(int, str)),
                             [var(x,int), var(y,str), linha(3)],
                             []),
        no(
            suposicoes_pendentes(str_nao_convertida, _, _, []),
            (suposicoes_pendentes(_,_,_,_) :- true),
            [
                no(\+ \+ confirmada(valor_veio_de_texto, _, _), teste,
                    [no(confirmada(valor_veio_de_texto, _, _), fato, [])])
            ]))).

teste_mock :-
    mock_diagnostico(D),
    mock_prova(P),
    explicar_diagnostico(D, P, Texto),
    writeln(Texto),
    nl.