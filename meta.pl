% meta.pl - Meta-interpretador com arvore de prova
%
% prova(+Objetivo, -Arvore)
%   Prova Objetivo percorrendo as clausulas de base.pl e regras.pl com
%   clause/2 e devolve a arvore da prova (em backtracking, uma arvore por
%   solucao).
%
% Arvore = no(Objetivo, Regra, Filhos)
%   Objetivo : o objetivo provado, ja instanciado
%   Regra    : fato                   - provado por um fato
%              (Cabeca :- Corpo)      - provado por uma regra (a clausula usada)
%              builtin                - predicado do sistema, chamado direto
%              negacao                - \+ G, com G sem prova
%              teste                  - \+ \+ G: G tem prova; o unico filho e a
%                                       primeira prova de G (mostra o motivo)
%   Filhos   : lista de arvores, uma por objetivo do corpo da regra
%              (vazia para fato, builtin e negacao)
%
% Limites: nao trata corte (!), disjuncao (;) nem if-then-else (->) no
% corpo das regras interpretadas. regras.pl foi escrito sem eles.

:- consult('regras.pl').

% ---------- Meta-interpretador ----------

% \+ \+ G: so testa G, sem repetir solucoes. Guarda a primeira prova de G
% como filho, para a explicacao poder dizer por que valeu.
prova(\+ (\+ G), no(\+ (\+ G), teste, [Arvore])) :-
    !,
    prova(G, Arvore),
    !.

% Negacao: prova se G nao tem prova. Vem antes dos built-ins porque
% \+ tambem e built-in.
prova(\+ G, no(\+ G, negacao, [])) :-
    !,
    \+ prova(G, _).

% Predicados do sistema (==, \==, nonvar/1, ...) e member/2: chamados
% direto, sem descer na implementacao deles.
prova(G, no(G, builtin, [])) :-
    eh_builtin(G),
    !,
    call(G).

% Fato
prova(G, no(G, fato, [])) :-
    clause(G, true).

% Regra
prova(G, no(G, (G :- Corpo), Filhos)) :-
    clause(G, Corpo),
    Corpo \== true,
    prova_corpo(Corpo, Filhos).

prova_corpo(true, []) :- !.
prova_corpo((A, B), Filhos) :-
    !,
    prova_corpo(A, FA),
    prova_corpo(B, FB),
    append(FA, FB, Filhos).
prova_corpo(G, [Arvore]) :-
    prova(G, Arvore).

eh_builtin(member(_, _)).
eh_builtin(G) :-
    predicate_property(G, built_in).

% ---------- Atalho: diagnostico com arvore ----------

% diagnostico(+Erro, +Estado, ?Causa, -Arvore)
% Prova causa_possivel/3 e devolve a arvore dessa prova.
diagnostico(Erro, Estado, Causa, Arvore) :-
    prova(causa_possivel(Erro, Estado, Causa), Arvore).

% ---------- Impressao da arvore (depuracao e demonstracao) ----------

imprimir_arvore(Arvore) :-
    imprimir_arvore(Arvore, 0).

imprimir_arvore(no(Objetivo, Regra, Filhos), Recuo) :-
    tab(Recuo),
    rotulo(Regra, Rotulo),
    format("~q  [~w]~n", [Objetivo, Rotulo]),
    Recuo1 is Recuo + 2,
    forall(member(Filho, Filhos), imprimir_arvore(Filho, Recuo1)).

rotulo(fato, fato).
rotulo(builtin, builtin).
rotulo(negacao, negacao).
rotulo(teste, teste).
rotulo((_ :- _), regra).
