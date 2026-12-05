:- consult('dcg.pl').
:- catch(consult('abducao.pl'), _, true).   % tenta carregar abducao (ignora se nao existir)

% interface.pl - Interface com o usuario
% Versao 2: menu com 4 opcoes + diagnosticar/3 (abducao) quando disponivel

% ---------- Ponto de entrada ----------
iniciar :-
    writeln('====================================='),
    writeln('  DETETIVE DE ERROS PYTHON           '),
    writeln('====================================='),
    writeln(''),
    writeln('Escolha o tipo de erro para diagnosticar:'),
    writeln('  1 - TypeError  (ex.: somar numero com texto)'),
    writeln('  2 - NameError  (ex.: usar variavel nao definida)'),
    writeln('  3 - KeyError   (ex.: acessar chave inexistente)'),
    writeln('  4 - TypeError  (NoneType + int)'),
    writeln('  0 - Sair'),
    write('Opcao: '),
    ler_termo(Opcao),
    executar(Opcao).

executar(0) :-
    writeln('Ate logo!').

executar(1) :-
    executar_type_error.

executar(2) :-
    executar_name_error.

executar(3) :-
    executar_key_error.

executar(4) :-
    executar_type_error_none.

executar(end_of_file) :-
    writeln('Entrada encerrada. Ate logo!').

executar(_) :-
    writeln('Opcao invalida. Tente de novo.'),
    nl,
    iniciar.

% ---------- Fluxo: TypeError ----------
executar_type_error :-
    nl,
    writeln('--- TypeError ---'),
    Tokens = [typeerror, ':', unsupported, operand, type, s, for, '+', ':', int, and, str],
    (   phrase(erro(E, O, T), Tokens)
    ->  format('~nMensagem interpretada:~n'),
        format('  Tipo de erro: ~w~n', [E]),
        format('  Operacao:     ~w~n', [O]),
        format('  Tipos:        ~w~n', [T]),
        perguntar_estado_type_error(O, T, Estado),
        (   inconsistencia(erro(type_error, O, T), Estado, Motivo)
        ->  mostrar_aviso_inconsistencia(Motivo)
        ;   format('~nEstado montado:~n'),
            imprimir_estado(Estado),
            nl,
            diagnosticar_e_mostrar(erro(type_error, O, T), Estado),
            nl
        )
    ;   writeln('Erro: mensagem nao reconhecida pela DCG.')
    ).

perguntar_estado_type_error(_O, tipos(T1, T2), Estado) :-
    nl,
    writeln('Agora preciso saber o estado do programa.'),
    format('O erro envolve os tipos ~w e ~w.~n', [T1, T2]),
    perguntar_inteiro('Quantas variaveis aparecem na linha do erro? ', 0, NumVars),
    perguntar_variaveis(NumVars, Vars),
    perguntar_inteiro('Em que linha ocorreu o erro? ', 1, Linha),
    append(Vars, [linha(Linha)], Estado).

perguntar_variaveis(0, []) :- !.
perguntar_variaveis(N, [var(Nome, Tipo)|Resto]) :-
    N > 0,
    perguntar_nome('Nome da variavel: ', Nome),
    perguntar_opcao('Tipo da variavel (int/str/float/nonetype): ', [int, str, float, nonetype], Tipo),
    N1 is N - 1,
    perguntar_variaveis(N1, Resto).

imprimir_estado([]).
imprimir_estado([Fato|Resto]) :-
    format('  ~w~n', [Fato]),
    imprimir_estado(Resto).

% ---------- Fluxo: NameError ----------
executar_name_error :-
    nl,
    writeln('--- NameError ---'),
    Tokens = [nameerror, ':', name, total, is, not, defined],
    (   phrase(erro(E, N), Tokens)
    ->  format('~nMensagem interpretada:~n'),
        format('  Tipo de erro: ~w~n', [E]),
        format('  Nome:         ~w~n', [N]),
        perguntar_estado_name_error(N, Estado),
        (   inconsistencia(erro(name_error, N), Estado, Motivo)
        ->  mostrar_aviso_inconsistencia(Motivo)
        ;   format('~nEstado montado:~n'),
            imprimir_estado(Estado),
            nl,
            diagnosticar_e_mostrar(erro(name_error, N), Estado),
            nl
        )
    ;   writeln('Erro: mensagem nao reconhecida pela DCG.')
    ).

perguntar_estado_name_error(nome(N), Estado) :-
    nl,
    writeln('Agora preciso saber o estado do programa.'),
    format('O erro envolve o nome "~w".~n', [N]),
    perguntar_opcao('Esse nome foi definido antes da linha do erro? (sim/nao): ', [sim, nao], Definida),
    perguntar_inteiro('Em que linha ocorreu o erro? ', 1, Linha),
    Estado = [definida_antes(N, Definida), linha(Linha)].

% ---------- Fluxo: KeyError ----------
executar_key_error :-
    nl,
    writeln('--- KeyError ---'),
    Tokens = [keyerror, ':', nome],
    (   phrase(erro(E, K), Tokens)
    ->  format('~nMensagem interpretada:~n'),
        format('  Tipo de erro: ~w~n', [E]),
        format('  Chave:        ~w~n', [K]),
        perguntar_estado_key_error(K, Estado),
        (   inconsistencia(erro(key_error, K), Estado, Motivo)
        ->  mostrar_aviso_inconsistencia(Motivo)
        ;   format('~nEstado montado:~n'),
            imprimir_estado(Estado),
            nl,
            diagnosticar_e_mostrar(erro(key_error, K), Estado),
            nl
        )
    ;   writeln('Erro: mensagem nao reconhecida pela DCG.')
    ).

perguntar_estado_key_error(chave(K), Estado) :-
    nl,
    writeln('Agora preciso saber o estado do programa.'),
    format('O erro envolve a chave "~w".~n', [K]),
    perguntar_opcao('A chave existe no dicionario? (sim/nao): ', [sim, nao], Existe),
    (   Existe == sim
    ->  perguntar_opcao('Qual o tipo REAL da chave? (int/str/float): ', [int, str, float], TipoReal),
        perguntar_opcao('Qual o tipo ESPERADO da chave? (int/str/float): ', [int, str, float], TipoEsperado),
        perguntar_inteiro('Em que linha ocorreu o erro? ', 1, Linha),
        Estado = [dict_tem_chave(K, sim),
                  tipo_chave(K, TipoReal),
                  tipo_chave_esperado(K, TipoEsperado),
                  linha(Linha)]
    ;   perguntar_inteiro('Em que linha ocorreu o erro? ', 1, Linha),
        Estado = [dict_tem_chave(K, nao), linha(Linha)]
    ).

% ---------- Fluxo: TypeError (NoneType + int) ----------
executar_type_error_none :-
    nl,
    writeln('--- TypeError (NoneType + int) ---'),
    Tokens = [typeerror, ':', unsupported, operand, type, s, for, '+', ':', nonetype, and, int],
    (   phrase(erro(E, O, T), Tokens)
    ->  format('~nMensagem interpretada:~n'),
        format('  Tipo de erro: ~w~n', [E]),
        format('  Operacao:     ~w~n', [O]),
        format('  Tipos:        ~w~n', [T]),
        perguntar_estado_type_error(O, T, Estado),
        (   inconsistencia(erro(type_error, O, T), Estado, Motivo)
        ->  mostrar_aviso_inconsistencia(Motivo)
        ;   format('~nEstado montado:~n'),
            imprimir_estado(Estado),
            nl,
            diagnosticar_e_mostrar(erro(type_error, O, T), Estado),
            nl
        )
    ;   writeln('Erro: mensagem nao reconhecida pela DCG.')
    ).

% ---------- Helper: diagnosticar (usa abducao se disponivel) ----------
diagnosticar_e_mostrar(Erro, Estado) :-
    (   current_predicate(diagnosticar/3),
        current_predicate(mostrar_resultado/1)
    ->  writeln('=== DIAGNOSTICO (abducao) ==='),
        diagnosticar(Erro, Estado, R),
        mostrar_resultado(R)
    ;   writeln('(abducao ainda nao disponivel; mostrando apenas o estado)')
    ).

% ---------- Validacao de consistencia ----------
inconsistencia(erro(type_error, _, tipos(T1, T2)), Estado, Motivo) :-
    findall(T, member(var(_, T), Estado), TiposEstado),
    (   \+ member(T1, TiposEstado)
    ->  format(atom(Motivo),
            'A mensagem de erro diz que um dos lados da operacao e do tipo ~w, mas nenhuma variavel do estado tem esse tipo.',
            [T1])
    ;   \+ member(T2, TiposEstado)
    ->  format(atom(Motivo),
            'A mensagem de erro diz que um dos lados da operacao e do tipo ~w, mas nenhuma variavel do estado tem esse tipo.',
            [T2])
    ;   fail
    ).

inconsistencia(erro(name_error, nome(N)), Estado, Motivo) :-
    member(definida_antes(N, sim), Estado),
    format(atom(Motivo),
        'A mensagem diz que "~w" nao esta definido, mas voce informou que foi definido antes da linha do erro.',
        [N]).

inconsistencia(erro(key_error, chave(K)), Estado, Motivo) :-
    member(dict_tem_chave(K, sim), Estado),
    member(tipo_chave(K, TR), Estado),
    member(tipo_chave_esperado(K, TE), Estado),
    TR == TE,
    format(atom(Motivo),
        'A mensagem diz que "~w" nao foi encontrada, mas voce informou que existe com o tipo correto (~w).',
        [K, TR]).

mostrar_aviso_inconsistencia(Motivo) :-
    nl,
    writeln('!!!! ATENCAO: INFORMACAO INCONSISTENTE !!!!'),
    nl,
    writeln(Motivo),
    nl,
    writeln('Isso pode indicar:'),
    writeln('  - Voce confundiu o tipo de alguma variavel'),
    writeln('  - A variavel nao e a que aparece na linha do erro'),
    writeln('  - O codigo tem outra variavel envolvida que voce nao mencionou'),
    nl,
    writeln('Sugestao: confira o codigo e tente novamente.'),
    nl.

% ---------- Leitura segura ----------
% Evita tres problemas do read/1 puro:
%   - 'Sim.' (maiuscula) vira variavel livre e casa com qualquer coisa;
%   - resposta fora da lista era tratada como 'nao' sem avisar;
%   - no fim da entrada, read/1 devolve end_of_file sem parar e o menu
%     entrava em laco infinito.

% ler_termo(-T): como read/1, mas erro de sintaxe vira '$sintaxe_invalida'
ler_termo(T) :-
    catch(read(T), error(syntax_error(_), _), T = '$sintaxe_invalida').

fim_da_entrada :-
    writeln('Entrada encerrada.'),
    halt.

% perguntar_opcao(+Prompt, +Validas, -Resposta): repete ate vir uma opcao da lista
perguntar_opcao(Prompt, Validas, Resposta) :-
    write(Prompt),
    ler_termo(R),
    (   R == end_of_file
    ->  fim_da_entrada
    ;   nonvar(R), memberchk(R, Validas)
    ->  Resposta = R
    ;   format('Resposta invalida. Use uma destas (minuscula, com ponto final): ~w~n', [Validas]),
        perguntar_opcao(Prompt, Validas, Resposta)
    ).

% perguntar_inteiro(+Prompt, +Minimo, -Resposta): repete ate vir um inteiro >= Minimo
perguntar_inteiro(Prompt, Minimo, Resposta) :-
    write(Prompt),
    ler_termo(R),
    (   R == end_of_file
    ->  fim_da_entrada
    ;   integer(R), R >= Minimo
    ->  Resposta = R
    ;   format('Resposta invalida. Digite um numero inteiro >= ~w, com ponto final.~n', [Minimo]),
        perguntar_inteiro(Prompt, Minimo, Resposta)
    ).

% perguntar_nome(+Prompt, -Nome): repete ate vir um nome (atomo) em minusculas
perguntar_nome(Prompt, Nome) :-
    write(Prompt),
    ler_termo(R),
    (   R == end_of_file
    ->  fim_da_entrada
    ;   atom(R), R \== '$sintaxe_invalida'
    ->  Nome = R
    ;   writeln('Resposta invalida. Digite um nome em minusculas, com ponto final.'),
        perguntar_nome(Prompt, Nome)
    ).
