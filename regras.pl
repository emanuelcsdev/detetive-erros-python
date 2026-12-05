% regras.pl - Regras de diagnostico
%
% Liga o que a DCG entendeu (Erro) e o que a interface coletou (Estado)
% as causas da base.pl.
%
% Erro   : termo montado a partir da saida da DCG
%            erro(type_error, Op, tipos(T1, T2))
%            erro(name_error, nome(N))
%            erro(key_error,  chave(K))
%
% Estado : lista de fatos produzida pela interface
%            var(Nome, Tipo), linha(L)
%            definida_antes(N, sim/nao)
%            dict_tem_chave(K, sim/nao)
%            tipo_chave(K, Tipo), tipo_chave_esperado(K, Tipo)
%
% Cada suposicao de uma causa (base.pl) fica, diante do estado, em uma de
% tres situacoes:
%   confirmada   - o estado prova que ela e verdadeira
%   contradita   - o estado prova que ela e falsa (a causa e descartada)
%   desconhecida - o estado nao diz nada (a abducao vai ter que assumir)
%
% Nao ha cortes (!) nem if-then-else aqui, para o meta-interpretador
% (meta.pl) conseguir percorrer as regras. Os unicos built-ins usados sao
% member/2, \+, \==, == e nonvar/1.

:- consult('base.pl').

:- discontiguous confirmada/3, contradita/3.

% ---------- Ponto de entrada ----------

% causa_possivel(+Erro, +Estado, ?Causa)
% Causa e possivel quando e do tipo do erro e nenhuma de suas suposicoes
% e contradita pelo estado. Vem em backtracking.
causa_possivel(Erro, Estado, Causa) :-
    tipo_do_erro(Erro, Tipo),
    causa(Tipo, Causa, Suposicoes, _Custo),
    sem_contradicao(Suposicoes, Erro, Estado).

tipo_do_erro(erro(Tipo, _, _), Tipo).
tipo_do_erro(erro(Tipo, _), Tipo).

sem_contradicao([], _, _).
sem_contradicao([S|Resto], Erro, Estado) :-
    \+ contradita(S, Erro, Estado),
    sem_contradicao(Resto, Erro, Estado).

% suposicoes_pendentes(+Causa, +Erro, +Estado, -Pendentes)
% Suposicoes da causa que o estado NAO confirma. Sao as que a abducao
% (Dia 6) precisa assumir; o custo efetivo e length(Pendentes).
suposicoes_pendentes(Causa, Erro, Estado, Pendentes) :-
    causa(_, Causa, Suposicoes, _),
    pendentes(Suposicoes, Erro, Estado, Pendentes).

pendentes([], _, _, []).
pendentes([S|Resto], Erro, Estado, Pendentes) :-
    % \+ \+ so testa, sem repetir a solucao quando ha mais de uma prova
    \+ \+ confirmada(S, Erro, Estado),
    pendentes(Resto, Erro, Estado, Pendentes).
pendentes([S|Resto], Erro, Estado, [S|Pendentes]) :-
    \+ confirmada(S, Erro, Estado),
    pendentes(Resto, Erro, Estado, Pendentes).

% ---------- type_error ----------

% valor_veio_de_texto: algum operando e str
confirmada(valor_veio_de_texto, erro(type_error, _, tipos(str, _)), _).
confirmada(valor_veio_de_texto, erro(type_error, _, tipos(_, str)), _).
contradita(valor_veio_de_texto, Erro, Estado) :-
    \+ confirmada(valor_veio_de_texto, Erro, Estado).

% tipo_misto: os dois operandos tem tipos diferentes
confirmada(tipo_misto, erro(type_error, _, tipos(T1, T2)), _) :-
    T1 \== T2.
contradita(tipo_misto, erro(type_error, _, tipos(T, T)), _).

% variavel_foi_reatribuida, outro_tipo_atribuido, dado_lido_de_arquivo,
% campo_nao_convertido: o estado atual nao traz fatos sobre isso
% (desconhecidas).

% valor_none: algum operando e None
confirmada(valor_none, erro(type_error, _, tipos(nonetype, _)), _).
confirmada(valor_none, erro(type_error, _, tipos(_, nonetype)), _).
contradita(valor_none, Erro, Estado) :-
    \+ confirmada(valor_none, Erro, Estado).

% funcao_retorna_none: so faz sentido se algum operando e None; se nenhum
% operando e NoneType, a causa funcao_sem_retorno e descartada.
contradita(funcao_retorna_none, Erro, Estado) :-
    \+ confirmada(valor_none, Erro, Estado).

% tentou_usar_como_numero: desconhecida
% (a interface nao pergunta sobre ela)

% ---------- name_error ----------

% uso_antes_da_atribuicao: se o nome ja estava definido antes da linha do
% erro, o uso nao veio antes da atribuicao.
% (== sim evita que uma resposta nao lida, variavel livre, case com sim.)
contradita(uso_antes_da_atribuicao, erro(name_error, nome(N)), Estado) :-
    member(definida_antes(N, Resposta), Estado),
    Resposta == sim.

% nome_escrito_diferente, nome_vem_de_modulo, modulo_nao_importado,
% fluxo_nao_passa_pela_definicao: desconhecidas.

% ---------- key_error ----------

% chave_nunca_inserida: a chave nao esta no dicionario
confirmada(chave_nunca_inserida, erro(key_error, chave(K)), Estado) :-
    member(dict_tem_chave(K, Resposta), Estado),
    Resposta == nao.
contradita(chave_nunca_inserida, erro(key_error, chave(K)), Estado) :-
    member(dict_tem_chave(K, Resposta), Estado),
    Resposta == sim.

% chave_existe: a chave esta no dicionario
confirmada(chave_existe, erro(key_error, chave(K)), Estado) :-
    member(dict_tem_chave(K, Resposta), Estado),
    Resposta == sim.
contradita(chave_existe, erro(key_error, chave(K)), Estado) :-
    member(dict_tem_chave(K, Resposta), Estado),
    Resposta == nao.

% tipo_diferente: o tipo real da chave difere do esperado
confirmada(tipo_diferente, erro(key_error, chave(K)), Estado) :-
    member(tipo_chave(K, Real), Estado),
    member(tipo_chave_esperado(K, Esperado), Estado),
    nonvar(Real), nonvar(Esperado),
    Real \== Esperado.
contradita(tipo_diferente, erro(key_error, chave(K)), Estado) :-
    member(tipo_chave(K, Real), Estado),
    member(tipo_chave_esperado(K, Esperado), Estado),
    nonvar(Real), nonvar(Esperado),
    Real == Esperado.

% condicao_nao_satisfeita: se a condicao que insere a chave nao foi
% satisfeita, a chave nao esta no dicionario. Logo, se ela esta, e falsa.
contradita(condicao_nao_satisfeita, erro(key_error, chave(K)), Estado) :-
    member(dict_tem_chave(K, Resposta), Estado),
    Resposta == sim.

% preenchimento_condicional, chave_depende_do_preenchimento: desconhecidas.
