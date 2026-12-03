% testes.pl - Casos de teste integrados
% Rodar com: ?- rodar_testes.
%
% Cobre:
%  - Casos consistentes (diagnostico esperado)
%  - Caso ambiguo (multiplas causas candidatas)
%  - Caso inconsistente (interface detecta contradicao)
%  - Caso de tipo de chave diferente (Lacuna 2)
%  - Integracao completa (diagnostico + prova + explicacao)

:- consult('meta.pl').
:- consult('interface.pl').
:- consult('explicacao.pl').

% ---------- Runner ----------
rodar_testes :-
    writeln('=== TESTES INTEGRADOS ==='),
    rodar_caso(type_error_consistente),
    rodar_caso(name_error_consistente),
    rodar_caso(key_error_consistente),
    rodar_caso(type_error_ambiguo),
    rodar_caso(type_error_inconsistente),
    rodar_caso(key_error_tipo_diferente),
    rodar_caso(integracao_explicacao),
    writeln('=== FIM ===').

rodar_caso(Nome) :-
    (   catch(caso(Nome, Esperado, Obtido), Erro,
              (format('  [ERRO]  ~w: ~w~n', [Nome, Erro]), fail))
    ->  (   Esperado == Obtido
        ->  format('  [OK]    ~w~n', [Nome])
        ;   format('  [FALHA] ~w~n    Esperado: ~w~n    Obtido:   ~w~n',
                  [Nome, Esperado, Obtido])
        )
    ;   format('  [ERRO]  ~w (caso falhou)~n', [Nome])
    ).

% ---------- Caso 1: TypeError consistente ----------
% x=int, y=str -> str_nao_convertida e candidata com 0 pendencias
caso(type_error_consistente,
     candidata(str_nao_convertida, 0),
     Obtido) :-
    Erro = erro(type_error, op(+), tipos(int, str)),
    Estado = [var(x,int), var(y,str), linha(3)],
    (   causa_possivel(Erro, Estado, str_nao_convertida),
        suposicoes_pendentes(str_nao_convertida, Erro, Estado, Pend)
    ->  length(Pend, N),
        Obtido = candidata(str_nao_convertida, N)
    ;   Obtido = nao_candidata
    ).

% ---------- Caso 2: NameError consistente ----------
% total nao definido antes -> usado_antes_de_definir e candidata
caso(name_error_consistente,
     candidata(usado_antes_de_definir),
     Obtido) :-
    Erro = erro(name_error, nome(total)),
    Estado = [definida_antes(total, nao), linha(7)],
    (   causa_possivel(Erro, Estado, usado_antes_de_definir)
    ->  Obtido = candidata(usado_antes_de_definir)
    ;   Obtido = nao_candidata
    ).

% ---------- Caso 3: KeyError consistente ----------
% chave nao existe -> chave_inexistente e candidata com 0 pendencias
caso(key_error_consistente,
     candidata(chave_inexistente, 0),
     Obtido) :-
    Erro = erro(key_error, chave(nome)),
    Estado = [dict_tem_chave(nome, nao), linha(5)],
    (   causa_possivel(Erro, Estado, chave_inexistente),
        suposicoes_pendentes(chave_inexistente, Erro, Estado, Pend)
    ->  length(Pend, N),
        Obtido = candidata(chave_inexistente, N)
    ;   Obtido = nao_candidata
    ).

% ---------- Caso 4: TypeError ambiguo ----------
% x=int, y=str -> multiplas candidatas; str_nao_convertida tem 0 pendencias
caso(type_error_ambiguo,
     ambiguo(str_nao_convertida, 0),
     Obtido) :-
    Erro = erro(type_error, op(+), tipos(int, str)),
    Estado = [var(x,int), var(y,str), linha(3)],
    findall(C, causa_possivel(Erro, Estado, C), Causas),
    length(Causas, Num),
    (   Num >= 2,
        member(str_nao_convertida, Causas),
        suposicoes_pendentes(str_nao_convertida, Erro, Estado, [])
    ->  Obtido = ambiguo(str_nao_convertida, 0)
    ;   Obtido = nao_ambiguo(Num)
    ).

% ---------- Caso 5: TypeError inconsistente ----------
% x=int, y=int -> interface deve detectar a contradicao (mensagem diz int/str)
caso(type_error_inconsistente,
     inconsistente,
     Obtido) :-
    Erro = erro(type_error, op(+), tipos(int, str)),
    Estado = [var(x,int), var(y,int), linha(3)],
    (   inconsistencia(Erro, Estado, _)
    ->  Obtido = inconsistente
    ;   Obtido = consistente
    ).

% ---------- Caso 6: KeyError com tipo diferente ----------
% chave existe, int != str -> tipo_da_chave_diferente e candidata com 0 pendencias
caso(key_error_tipo_diferente,
     candidata(tipo_da_chave_diferente, 0),
     Obtido) :-
    Erro = erro(key_error, chave(nome)),
    Estado = [dict_tem_chave(nome, sim),
              tipo_chave(nome, int),
              tipo_chave_esperado(nome, str),
              linha(5)],
    (   causa_possivel(Erro, Estado, tipo_da_chave_diferente),
        suposicoes_pendentes(tipo_da_chave_diferente, Erro, Estado, Pend)
    ->  length(Pend, N),
        Obtido = candidata(tipo_da_chave_diferente, N)
    ;   Obtido = nao_candidata
    ).

% ---------- Caso 7: Integracao completa (diagnostico + prova + explicacao) ----------
% O pipeline inteiro deve produzir texto nao vazio
caso(integracao_explicacao,
     texto_gerado,
     Obtido) :-
    Erro = erro(type_error, op(+), tipos(int, str)),
    Estado = [var(x,int), var(y,str), linha(3)],
    (   diagnostico(Erro, Estado, Causa, ArvoreCausa),
        prova(suposicoes_pendentes(Causa, Erro, Estado, Pendentes), ArvoreSuposicoes),
        explicar_diagnostico(ArvoreCausa, Causa, ArvoreSuposicoes, Pendentes, Texto),
        atom(Texto),
        atom_length(Texto, Len),
        Len > 0
    ->  Obtido = texto_gerado
    ;   Obtido = sem_texto
    ).

% ---------- Caso 8 (FUTURO): abducao escolhe a de menor custo ----------
% Descomentar quando abducao.pl existir no main.
%
% caso(abducao_escolhe_menor_custo,
%      escolhe(str_nao_convertida, 0),
%      Obtido) :-
%     Erro = erro(type_error, op(+), tipos(int, str)),
%     Estado = [var(x,int), var(y,str), linha(3)],
%     (   melhor_causa(Erro, Estado, Causa, Custo, _Alternativas)
%     ->  Obtido = escolhe(Causa, Custo)
%     ;   Obtido = sem_escolha
%     ).