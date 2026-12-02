:- consult('dcg.pl').

% interface.pl - Interface com o usuário
% Versão 1: menu com mensagens pré-definidas + perguntas de estado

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
    writeln('  0 - Sair'),
    write('Opcao: '),
    read(Opcao),
    executar(Opcao).

executar(0) :-
    writeln('Ate logo!').

executar(1) :-
    executar_type_error.

executar(2) :-
    executar_name_error.

executar(3) :-
    executar_key_error.

executar(_) :-
    writeln('Opcao invalida. Tente de novo.'),
    nl,
    iniciar.

% ---------- Fluxo: TypeError ----------
executar_type_error :-
    nl,
    writeln('--- TypeError ---'),
    % Mensagem pre-definida (demonstracao)
    Tokens = [typeerror, ':', unsupported, operand, type, s, for, '+', ':', int, and, str],
    % Usa a DCG para interpretar
    (   phrase(erro(E, O, T), Tokens)
    ->  format('~nMensagem interpretada:~n'),
        format('  Tipo de erro: ~w~n', [E]),
        format('  Operacao:     ~w~n', [O]),
        format('  Tipos:        ~w~n', [T]),
        % Perguntar o estado
                perguntar_estado_type_error(O, T, Estado),
        (   inconsistencia(erro(type_error, O, T), Estado, Motivo)
        ->  mostrar_aviso_inconsistencia(Motivo)
        ;   format('~nEstado montado:~n'),
            imprimir_estado(Estado),
            nl,
            writeln('Estado consistente. Prosseguindo com o diagnostico...'),
            nl
        )
    ;   writeln('Erro: mensagem nao reconhecida pela DCG.')
    ).

% Perguntas especificas para TypeError
perguntar_estado_type_error(_O, tipos(T1, T2), Estado) :-
    nl,
    writeln('Agora preciso saber o estado do programa.'),
    format('O erro envolve os tipos ~w e ~w.~n', [T1, T2]),
    % Perguntar sobre variaveis
    write('Quantas variaveis aparecem na linha do erro? '),
    read(NumVars),
    perguntar_variaveis(NumVars, Vars),
    % Perguntar a linha
    write('Em que linha ocorreu o erro? '),
    read(Linha),
    % Montar o estado
    append(Vars, [linha(Linha)], Estado).

% Perguntar sobre cada variavel
perguntar_variaveis(0, []) :- !.
perguntar_variaveis(N, [var(Nome, Tipo)|Resto]) :-
    N > 0,
    write('Nome da variavel: '),
    read(Nome),
    write('Tipo da variavel (int/str/float): '),
    read(Tipo),
    N1 is N - 1,
    perguntar_variaveis(N1, Resto).

% Imprimir o estado de forma legivel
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
            writeln('Estado consistente. Prosseguindo com o diagnostico...'),
            nl
        )
    ;   writeln('Erro: mensagem nao reconhecida pela DCG.')
    ).

perguntar_estado_name_error(nome(N), Estado) :-
    nl,
    writeln('Agora preciso saber o estado do programa.'),
    format('O erro envolve o nome "~w".~n', [N]),
    write('Esse nome foi definido antes da linha do erro? (sim/nao): '),
    read(Definida),
    write('Em que linha ocorreu o erro? '),
    read(Linha),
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
            writeln('Estado consistente. Prosseguindo com o diagnostico...'),
            nl
        )
    ;   writeln('Erro: mensagem nao reconhecida pela DCG.')
    ).

perguntar_estado_key_error(chave(K), Estado) :-
    nl,
    writeln('Agora preciso saber o estado do programa.'),
    format('O erro envolve a chave "~w".~n', [K]),
    write('A chave existe no dicionario? (sim/nao): '),
    read(Existe),
    (   Existe == sim
    ->  write('Qual o tipo REAL da chave? (int/str/float): '),
        read(TipoReal),
        write('Qual o tipo ESPERADO da chave? (int/str/float): '),
        read(TipoEsperado),
        write('Em que linha ocorreu o erro? '),
        read(Linha),
        Estado = [dict_tem_chave(K, sim),
                  tipo_chave(K, TipoReal),
                  tipo_chave_esperado(K, TipoEsperado),
                  linha(Linha)]
    ;   write('Em que linha ocorreu o erro? '),
        read(Linha),
        Estado = [dict_tem_chave(K, nao), linha(Linha)]
    ).

% ---------- Validacao de consistencia ----------
% Detecta inconsistencia entre o erro (vindo da DCG) e o estado (informado pelo usuario).
% Se encontrar, unifica Motivo com o texto explicativo.
% Se NAO encontrar, falha (retorna false).

% TypeError: os tipos da mensagem devem aparecer no estado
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

% NameError: se a mensagem diz "nao definido", o usuario nao pode ter dito "definido antes"
inconsistencia(erro(name_error, nome(N)), Estado, Motivo) :-
    member(definida_antes(N, sim), Estado),
    format(atom(Motivo),
        'A mensagem diz que "~w" nao esta definido, mas voce informou que foi definido antes da linha do erro.',
        [N]).

% KeyError: se a mensagem diz "nao encontrada", mas a chave existe COM o tipo correto, e contraditorio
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