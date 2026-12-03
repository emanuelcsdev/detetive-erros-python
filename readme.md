# 🕵️ Detetive de Erros Python

**Diagnóstico explicável de erros em Python via meta-interpretador abdutivo em Prolog.**

Sistema que recebe uma mensagem de erro do Python e um estado simplificado do programa, e devolve:
- o diagnóstico (que erro é);
- a causa mais provável (com justificativa);
- uma explicação em português passo a passo;
- uma correção sugerida.

O diferencial é que a explicação **não é uma mensagem pronta**: é **derivada de uma árvore de prova** construída por um meta-interpretador em Prolog.

---

## 📋 O problema

Alunos iniciantes recebem mensagens de erro do Python que não entendem. Ferramentas atuais (editores, IAs, fóruns) dão respostas prontas, sem explicar o raciocínio. O aluno corrige o erro pontual, mas não aprende o conceito.

## 💡 A proposta

Um sistema que, dada a mensagem e o estado, é capaz de:

1. **Interpretar** a mensagem (DCG)
2. **Diagnosticar** a causa provável (base + regras)
3. **Comparar** hipóteses (abdução por comparação de suposições)
4. **Explicar** o raciocínio em português (árvore de prova)
5. **Sugerir** a correção

## 🧠 Por que Prolog?

O coração é um **meta-interpretador** (programa Prolog que interpreta programas Prolog). Não faz sentido em outra linguagem sem reimplementar a própria linguagem. Todas as camadas são Prolog:

| Camada | Arquivo | O que faz |
|--------|---------|-----------|
| Parsing | `dcg.pl` | Interpreta a mensagem de erro |
| Base | `base.pl` | Fatos: causas, suposições, correções |
| Regras | `regras.pl` | Liga DCG + estado → base |
| Interface | `interface.pl` | Perguntas ao usuário + validação de consistência |
| Meta | `meta.pl` | Constrói a árvore de prova |
| Abdução | `abducao.pl` | Escolhe a causa de menor custo |
| Explicação | `explicacao.pl` | Gera texto em português |
| Testes | `testes.pl` | Casos integrados |

## 🔄 Fluxo

```
Usuário digita mensagem + estado
        ↓
DCG traduz a mensagem em estrutura lógica
        ↓
Base de conhecimento é consultada
        ↓
Meta-interpretador constrói a árvore de prova
        ↓
Abdução compara suposições e escolhe a causa
        ↓
Explicação em português é gerada
        ↓
Saída: diagnóstico + causa + justificativa + correção
```

## 🚀 Como rodar

### Pré-requisitos

- [SWI-Prolog](https://www.swi-prolog.org/Download.html) instalado

### Execução

```bash
swipl
```

Dentro do SWI-Prolog:

```prolog
[interface].
iniciar.
```

Escolha o tipo de erro (1 = TypeError, 2 = NameError, 3 = KeyError) e responda às perguntas.

### Testes

```prolog
[testes].
rodar_testes.
```

## 📝 Exemplo de uso

**Entrada:**
- Mensagem: `TypeError: unsupported operand type(s) for +: 'int' and 'str'`
- Estado: `x` é inteiro, `y` é texto, linha 3

**Saída (resumida):**
- **Diagnóstico:** erro de tipo na operação `+`
- **Causa provável:** `str_nao_convertida` (0 suposições pendentes)
- **Causas alternativas:** `variavel_reatribuida` (2 suposições pendentes)
- **Explicação:** derivada da árvore de prova
- **Correção:** converter `y` com `int(y)` antes da soma

## 📐 Escopo

- **3 tipos de erro:** `TypeError`, `NameError`, `KeyError`
- **Estado:** informado manualmente pelo usuário
- **Abdução:** por comparação de suposições (não por busca completa)
- **Interface:** terminal

## 👥 Equipe

| Nome | Responsabilidade |
|------|------------------|
| Emanuel Victor | DCG, interface, explicação, testes |
| Pedro Carlos | Base, regras, meta-interpretador, abdução |

## 📚 Referências

- [Learn Prolog Now!](https://learnprolognow.org)
- [SWI-Prolog Documentation](https://www.swi-prolog.org)
- MEIDANIS, João. **MC336 - Programação Lógica: Apostila de Prolog**. Campinas: IC/Unicamp, 2010.

---

*Projeto acadêmico — Lógica Aplicada à Computação, Tatiana Araújo, UFPB, 03/12/2026.*
