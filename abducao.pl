% ============================================================
% abducao.pl - Abducao: escolhe a causa mais simples
% ============================================================
% Ideia: dado o erro (DCG) e o estado (interface), cada causa da base.pl
% e uma HIPOTESE que explicaria o erro. Uma hipotese so e viavel se o
% estado nao contradiz nenhuma de suas suposicoes (causa_possivel/3,
% regras.pl). Dentre as viaveis, a melhor e a que precisa ASSUMIR menos
% coisas, isto e, a de menos suposicoes pendentes (as que o estado nao
% confirma). Isso e a "navalha de Occam" da abducao.
%
% Hipotese = hipotese(Causa, Pendentes, CustoEfetivo, CustoTotal)
%   Pendentes     : suposicoes que o estado NAO confirma (as "assumidas")
%   CustoEfetivo  : length(Pendentes)         -> criterio principal
%   CustoTotal    : length(todas suposicoes)  -> desempate na ordenacao
%
% Resultado de diagnosticar/3:
%   sem_diagnostico              - nenhuma causa sobrou
%   unico(Melhor, Outras)        - uma causa vence sozinha
%   ambiguo(Empatadas, Outras)   - 2+ causas empatam no menor custo efetivo
%                                  (a interface deve fazer mais perguntas;
%                                   veja suposicoes_distintivas/2)
%
% Uso:
%   ?- diagnosticar(erro(name_error, nome(total)),
%                   [definida_antes(total, nao), linha(5)], R),
%      mostrar_resultado(R).
% ============================================================

:- ensure_loaded('base.pl').
:- ensure_loaded('regras.pl').
:- ensure_loaded('meta.pl').
:- ensure_loaded('explicacao.pl').

% ---------- 1. Coletar hipoteses ----------

% hipotese_possivel(+Erro, +Estado, -Hipotese)
% Em backtracking, uma hipotese por causa nao contradita.
hipotese_possivel(Erro, Estado, hipotese(Causa, Pendentes, CustoEf, CustoTotal)) :-
    causa_possivel(Erro, Estado, Causa),
    causa(_, Causa, Suposicoes, _),
    suposicoes_pendentes(Causa, Erro, Estado, Pendentes),
    length(Pendentes, CustoEf),
    length(Suposicoes, CustoTotal).

% hipoteses(+Erro, +Estado, -Hipoteses)
% Todas as hipoteses viaveis, da mais simples para a mais complexa.
% Ordem: CustoEfetivo, depois CustoTotal. keysort/2 e estavel, entao
% empates completos mantem a ordem da base.pl.
hipoteses(Erro, Estado, Hipoteses) :-
    findall(k(CE, CT)-H,
            (   hipotese_possivel(Erro, Estado, H),
                H = hipotese(_, _, CE, CT)
            ),
            Pares),
    keysort(Pares, Ordenados),
    pairs_values(Ordenados, Hipoteses).

% ---------- 2. Comparar custos e escolher ----------

% diagnosticar(+Erro, +Estado, -Resultado)
diagnosticar(Erro, Estado, Resultado) :-
    hipoteses(Erro, Estado, Hipoteses),
    classificar(Hipoteses, Resultado).

classificar([], sem_diagnostico).
classificar([Melhor|Resto], Resultado) :-
    Melhor = hipotese(_, _, Custo, _),
    separar_empatadas(Resto, Custo, Empatadas, Outras),
    (   Empatadas == []
    ->  Resultado = unico(Melhor, Outras)
    ;   Resultado = ambiguo([Melhor|Empatadas], Outras)
    ).

% Pega do inicio da lista (ja ordenada) as hipoteses com o mesmo custo
% efetivo do melhor.
separar_empatadas([H|T], Custo, [H|Empatadas], Outras) :-
    H = hipotese(_, _, Custo, _),
    !,
    separar_empatadas(T, Custo, Empatadas, Outras).
separar_empatadas(Resto, _, [], Resto).

% Atalho: a melhor causa (a primeira em caso de empate).
% abduzir(+Erro, +Estado, -Causa, -Pendentes)
abduzir(Erro, Estado, Causa, Pendentes) :-
    hipoteses(Erro, Estado, [hipotese(Causa, Pendentes, _, _)|_]).

% ---------- 3. Desfazer ambiguidade ----------

% suposicoes_distintivas(+HipotesesEmpatadas, -Suposicoes)
% Suposicoes pendentes que NAO aparecem em todas as hipoteses empatadas.
% Perguntar ao usuario sobre elas e o que separa as causas.
suposicoes_distintivas(Hipoteses, Distintivas) :-
    findall(S,
            (   member(hipotese(_, P, _, _), Hipoteses),
                member(S, P)
            ),
            Todas),
    sort(Todas, Unicas),
    include(nao_esta_em_todas(Hipoteses), Unicas, Distintivas).

nao_esta_em_todas(Hipoteses, S) :-
    \+ forall(member(hipotese(_, P, _, _), Hipoteses), memberchk(S, P)).

% ---------- 4. Ligacao com meta.pl / explicacao.pl ----------

% arvores_da_hipotese(+Erro, +Estado, +Hipotese, -ArvCausa, -ArvSuposicoes)
% ArvCausa       : por que a causa e possivel (nada a contradiz)
% ArvSuposicoes  : quais suposicoes ficaram pendentes e por que
arvores_da_hipotese(Erro, Estado, hipotese(Causa, _, _, _), ArvCausa, ArvSup) :-
    once(prova(causa_possivel(Erro, Estado, Causa), ArvCausa)),
    once(prova(suposicoes_pendentes(Causa, Erro, Estado, _), ArvSup)).

% explicar_hipotese(+Erro, +Estado, +Hipotese, -Texto)
explicar_hipotese(Erro, Estado, hipotese(Causa, Pendentes, _, _), Texto) :-
    arvores_da_hipotese(Erro, Estado, hipotese(Causa, Pendentes, _, _), ArvC, ArvS),
    explicar_diagnostico(ArvC, Causa, ArvS, Pendentes, Texto).

% ---------- 5. Apresentacao em portugues ----------

mostrar_resultado(sem_diagnostico) :-
    writeln('Nao encontrei nenhuma causa compativel com as respostas dadas.'),
    writeln('Talvez alguma resposta esteja errada ou o erro fuja da base.').
mostrar_resultado(unico(Melhor, Outras)) :-
    writeln('Causa mais provavel:'),
    mostrar_hipotese(Melhor),
    mostrar_outras(Outras).
mostrar_resultado(ambiguo(Empatadas, Outras)) :-
    writeln('Ha mais de uma causa igualmente simples:'),
    forall(member(H, Empatadas), mostrar_hipotese(H)),
    suposicoes_distintivas(Empatadas, Dist),
    (   Dist == []
    ->  true
    ;   format('~nPara decidir entre elas, preciso saber sobre: ~w~n', [Dist])
    ),
    mostrar_outras(Outras).

mostrar_hipotese(hipotese(Causa, Pendentes, CustoEf, _)) :-
    format('  * ~w (custo ~w)~n', [Causa, CustoEf]),
    (   descricao(Causa, D) -> format('      O que houve: ~w~n', [D]) ; true ),
    (   Pendentes == []
    ->  writeln('      Suposicoes a assumir: nenhuma (tudo confirmado)')
    ;   format('      Suposicoes a assumir: ~w~n', [Pendentes])
    ),
    (   correcao(Causa, C) -> format('      Correcao: ~w~n', [C]) ; true ).

mostrar_outras([]) :- !.
mostrar_outras(Outras) :-
    format('~nOutras causas possiveis, menos simples:~n'),
    forall(member(hipotese(C, P, CE, _), Outras),
           format('  - ~w (custo ~w, assumir ~w)~n', [C, CE, P])).

% ---------- 6. Casos de demonstracao ----------

% 1) TypeError com str no meio: uma causa sem nada a assumir.
teste_abducao_type_unico :-
    Erro = erro(type_error, op(+), tipos(int, str)),
    Estado = [var(x, int), var(y, str), linha(3)],
    diagnosticar(Erro, Estado, R),
    mostrar_resultado(R).

% 2) TypeError sem str (int e float): str_nao_convertida e descartada e
%    sobram duas causas empatadas -> ambiguidade.
teste_abducao_type_ambiguo :-
    Erro = erro(type_error, op(+), tipos(int, float)),
    diagnosticar(Erro, [var(a, int), var(b, float), linha(2)], R),
    mostrar_resultado(R).

% 3) NameError: erro_de_digitacao vence; as outras empatam entre si.
teste_abducao_name :-
    Erro = erro(name_error, nome(total)),
    Estado = [definida_antes(total, nao), linha(5)],
    diagnosticar(Erro, Estado, R),
    mostrar_resultado(R).

% 4) KeyError com chave ausente: chave_inexistente (0) vs
%    dicionario_nao_preenchido (3).
teste_abducao_key :-
    Erro = erro(key_error, chave(nome)),
    Estado = [dict_tem_chave(nome, nao), linha(7)],
    diagnosticar(Erro, Estado, R),
    mostrar_resultado(R).

teste_abducao :-
    forall(member(T, [teste_abducao_type_unico, teste_abducao_type_ambiguo,
                      teste_abducao_name, teste_abducao_key]),
           (   format('~n=== ~w ===~n', [T]),
               (   call(T) -> true ; format('FALHOU: ~w~n', [T]) )
           )).
