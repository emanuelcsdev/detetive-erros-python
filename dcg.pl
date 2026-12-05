% DCG auxiliar: reconhece operadores válidos
operador(op(+)) --> ['+'].
operador(op(-)) --> ['-'].
operador(op(*)) --> ['*'].
operador(op(/)) --> ['/'].

% DCG auxiliar: reconhece tipos válidos
tipo(int) --> [int].
tipo(str) --> [str].
tipo(float) --> [float].
tipo(nonetype) --> [nonetype].

% DCG principal: usa as auxiliares
erro(type_error, Op, tipos(T1, T2)) -->
    [typeerror, ':', unsupported, operand, type, s, for],
    operador(Op),
    [':'],
    tipo(T1),
    [and],
    tipo(T2).

% DCG para NameError
% Mensagem: NameError: name 'total' is not defined
% Tokens (sem aspas no nome): [nameerror, ':', name, total, is, not, defined]
erro(name_error, nome(N)) -->
    [nameerror, ':', name, N, is, not, defined].

% DCG para KeyError
% Mensagem: KeyError: 'nome'
% Tokens (sem aspas na chave): [keyerror, ':', nome]
erro(key_error, chave(K)) -->
    [keyerror, ':', K].