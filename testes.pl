:- discontiguous caso/3.
% testes.pl - Casos de teste integrados
% Rodar com: ?- rodar_testes.
%
% Funciona com ou sem abducao.pl:
%   - Se abducao.pl estiver presente, o Caso 8 roda e valida a escolha.
%   - Se nao estiver, o Caso 8 mostra [SKIP] em vez de falhar.

:- consult('meta.pl').
:- consult('interface.pl').
:- consult('explicacao.pl').
:- catch(consult('abducao.pl'), _, true).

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
    rodar_caso(abducao_escolhe_menor_custo),
    rodar_caso(none_escolhe_none_nao_convertido),
    rodar_caso(int_str_sem_funcao_sem_retorno),
    rodar_caso(var_nonetype_solta_nao_muda_diagnostico),
    rodar_caso(var_str_solta_nao_muda_diagnostico),
    writeln('=== FIM ===').

rodar_caso(Nome) :-
    (   catch(caso(Nome, Esperado, Obtido), Erro,
              (format('  [ERRO]  ~w: ~w~n', [Nome, Erro]), fail))
    ->  (   Obtido == skip
        ->  format('  [SKIP]  ~w~n', [Nome])
        ;   Esperado == Obtido
        ->  format('  [OK]    ~w~n', [Nome])
        ;   format('  [FALHA] ~w~n    Esperado: ~w~n    Obtido:   ~w~n',
                  [Nome, Esperado, Obtido])
        )
    ;   format('  [ERRO]  ~w (caso falhou)~n', [Nome])
    ).

% ---------- Caso 1: TypeError consistente ----------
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

% ---------- Caso 7: Integracao completa ----------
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

% ---------- Caso 8: abducao escolhe a de menor custo ----------
% Se abducao.pl nao estiver disponivel, retorna skip (nao falha).
caso(abducao_escolhe_menor_custo,
     escolhe(str_nao_convertida, 0),
     Obtido) :-
    Erro = erro(type_error, op(+), tipos(int, str)),
    Estado = [var(x,int), var(y,str), linha(3)],
    (   current_predicate(abduzir/4)
    ->  (   abduzir(Erro, Estado, Causa, Pendentes)
        ->  length(Pendentes, N),
            Obtido = escolhe(Causa, N)
        ;   Obtido = sem_escolha
        )
    ;   Obtido = skip
    ).

% ---------- Casos 9 a 12: causas de None e variaveis soltas no estado ----------
% Protegem regras.pl contra dois bugs:
%   - funcao_sem_retorno aparecia como causa de qualquer TypeError;
%   - uma variavel str (ou nonetype) qualquer do estado confirmava
%     str_nao_convertida (ou none_nao_convertido), mesmo sem esse tipo no erro.

% resultado_unico(+Erro, +Estado, -Obtido)
% Obtido = unico(Causa) se o diagnostico tem vencedor unico; skip sem abducao.pl.
resultado_unico(Erro, Estado, Obtido) :-
    (   current_predicate(diagnosticar/3)
    ->  diagnosticar(Erro, Estado, R),
        (   R = unico(hipotese(Causa, _, _, _), _)
        ->  Obtido = unico(Causa)
        ;   Obtido = outro(R)
        )
    ;   Obtido = skip
    ).

% Caso 9: NoneType + int escolhe none_nao_convertido
caso(none_escolhe_none_nao_convertido,
     unico(none_nao_convertido),
     Obtido) :-
    Erro = erro(type_error, op(+), tipos(nonetype, int)),
    Estado = [var(a, nonetype), var(b, int), linha(2)],
    resultado_unico(Erro, Estado, Obtido).

% Caso 10: int + str nao tem None, entao funcao_sem_retorno nao e causa possivel
caso(int_str_sem_funcao_sem_retorno,
     nao_lista,
     Obtido) :-
    Erro = erro(type_error, op(+), tipos(int, str)),
    Estado = [var(x, int), var(y, str), linha(3)],
    findall(C, causa_possivel(Erro, Estado, C), Causas),
    (   memberchk(funcao_sem_retorno, Causas)
    ->  Obtido = lista
    ;   Obtido = nao_lista
    ).

% Caso 11: int + str com uma variavel nonetype solta continua dando str_nao_convertida
caso(var_nonetype_solta_nao_muda_diagnostico,
     unico(str_nao_convertida),
     Obtido) :-
    Erro = erro(type_error, op(+), tipos(int, str)),
    Estado = [var(x, int), var(y, str), var(z, nonetype), linha(3)],
    resultado_unico(Erro, Estado, Obtido).

% Caso 12: NoneType + int com uma variavel str solta continua dando none_nao_convertido
caso(var_str_solta_nao_muda_diagnostico,
     unico(none_nao_convertido),
     Obtido) :-
    Erro = erro(type_error, op(+), tipos(nonetype, int)),
    Estado = [var(a, nonetype), var(b, int), var(c, str), linha(2)],
    resultado_unico(Erro, Estado, Obtido).
