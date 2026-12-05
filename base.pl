% base.pl - Base de conhecimento dos 3 erros core
%
% Formato combinado com a DCG:
%   causa(Tipo, Nome, Suposicoes, Custo)
%   - Tipo: type_error | name_error | key_error
%   - Suposicoes: lista de coisas que precisam ser verdade para a causa valer
%   - Custo: length(Suposicoes). Menos suposicoes = causa mais simples.
%
% Textos usados pela explicacao:
%   descricao(Nome, Texto)
%   correcao(Nome, Texto)

% ---------- type_error ----------
causa(type_error, str_nao_convertida,
      [valor_veio_de_texto], 1).
causa(type_error, variavel_reatribuida,
      [variavel_foi_reatribuida, outro_tipo_atribuido], 2).
causa(type_error, dado_externo_misto,
      [dado_lido_de_arquivo, campo_nao_convertido, tipo_misto], 3).
causa(type_error, none_nao_convertido, [valor_none], 1).
causa(type_error, funcao_sem_retorno, [funcao_retorna_none, tentou_usar_como_numero], 2).

% ---------- name_error ----------
causa(name_error, erro_de_digitacao,
      [nome_escrito_diferente], 1).
causa(name_error, falta_import,
      [nome_vem_de_modulo, modulo_nao_importado], 2).
causa(name_error, usado_antes_de_definir,
      [uso_antes_da_atribuicao, fluxo_nao_passa_pela_definicao], 2).

% ---------- key_error ----------
causa(key_error, chave_inexistente,
      [chave_nunca_inserida], 1).
causa(key_error, tipo_da_chave_diferente,
      [chave_existe, tipo_diferente], 2).
causa(key_error, dicionario_nao_preenchido,
      [preenchimento_condicional, condicao_nao_satisfeita,
       chave_depende_do_preenchimento], 3).

% ---------- descricoes ----------
descricao(str_nao_convertida,
          "um dos operandos e texto (por exemplo, vindo de input()) e nao foi convertido").
descricao(variavel_reatribuida,
          "a variavel foi reatribuida mais acima com um valor de outro tipo").
descricao(dado_externo_misto,
          "dados lidos de arquivo, CSV ou JSON chegam como texto e foram misturados com numeros").
descricao(erro_de_digitacao,
          "o nome foi escrito diferente de como foi definido").
descricao(falta_import,
          "o nome pertence a um modulo que nao foi importado").
descricao(usado_antes_de_definir,
          "o nome e usado antes da linha que o define").
descricao(chave_inexistente,
          "a chave nunca foi inserida no dicionario (ou foi escrita diferente)").
descricao(tipo_da_chave_diferente,
          "a chave existe, mas com outro tipo (por exemplo 1 e \"1\")").
descricao(dicionario_nao_preenchido,
          "o dicionario so e preenchido em um caminho condicional que nao rodou").
descricao(none_nao_convertido,
          "um dos operandos e None (por exemplo, uma funcao que nao retornou valor)").
descricao(funcao_sem_retorno,
          "a funcao nao tem return, entao retorna None implicitamente").

% ---------- correcoes ----------
correcao(str_nao_convertida,
         "converta com int() ou float() antes da operacao, ou use str() para concatenar").
correcao(variavel_reatribuida,
         "revise onde a variavel muda de valor e mantenha o tipo consistente").
correcao(dado_externo_misto,
         "converta os campos para o tipo certo logo apos a leitura").
correcao(erro_de_digitacao,
         "compare o nome usado com o nome definido, letra por letra").
correcao(falta_import,
         "adicione o import correspondente no topo do arquivo").
correcao(usado_antes_de_definir,
         "mova a atribuicao para antes do primeiro uso").
correcao(chave_inexistente,
         "confira as chaves com dict.keys() ou use dict.get(chave)").
correcao(tipo_da_chave_diferente,
         "converta a chave para o mesmo tipo usado ao inserir").
correcao(dicionario_nao_preenchido,
         "inicialize o dicionario com valores padrao antes do fluxo condicional").
correcao(none_nao_convertido,
         "verifique se a variavel nao e None antes da operacao").
correcao(funcao_sem_retorno,
         "adicione return na funcao ou trate o None").












