# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

Biblioteca de interface em modo texto, em Ada, escrita do zero no modelo do Turbo Vision.
Código, comentários e documentação são em português; identificadores e comentários sem acento
(os textos exibidos na tela podem ter).

`CONTEXTO.md` guarda objetivo, decisões e próximo passo entre sessões; leia antes de propor
funcionalidades e atualize quando o estado mudar. `README.md` traz as teclas, a tabela de
equivalência Turbo Vision → Ada e o que ainda falta.

## Compilar e rodar

    gprbuild -p -P tv.gpr                      # compila tudo (modo texto)
    ./bin/texto/demo
    gprbuild -p -P tv.gpr -c -u views.adb      # compila só uma unidade

- Precisa de GNAT, gprbuild e um sistema POSIX (`terminal.c` usa termios, poll e ioctl):
  não compila nativamente no Windows. O terminal deve ser UTF-8 com mouse SGR.
- Não há testes automatizados nem linter. A verificação é compilar sem avisos (`-gnatwa`) e
  exercitar a `demo` no terminal (foi testada em Linux dentro do tmux; NetBSD não testado).
- `tv.gpr` usa `-gnat2012` (nada de Ada 2022), `-gnatW8` (fontes em UTF-8) e `-gnata`.

## Arquitetura

Camadas, de baixo para cima:

- `src/tela.ads` é o contrato com o backend (células, cores, eventos). O corpo fica em
  `src/backend/$MODO/`; hoje só existe `texto` (`tela.adb` + `terminal.c`). O modo gráfico
  planejado é outro corpo do mesmo `Tela`, portanto nada acima pode depender de terminal.
- `Views`: `View` e `Group`, desenho com recorte (`Pincel`) e roteamento de eventos.
- `Windows` (`Window`, `Dialog`, `Desktop`), `Controls` e `Menus`.
- `Apps`: laço principal (redesenha tudo, lê um evento, despacha) e diálogos modais.

`demo/demo.adb` é o exemplo de uso e o programa principal do projeto.

### Eventos

- `Tratar` consome um evento mudando `E.Tipo` para `Nenhum`, ou o troca por `Comando`, que
  sobe até `Apps`. `Comando = 0` é ignorado; `Cluster` usa isso para que o `Group` lhe dê o
  foco depois de um Alt+letra.
- Comandos da aplicação começam em `Cm_Usuario` (100). `Cm_Sair` e `Cm_Fechar` são tratados
  por `Apps`; os demais chegam a `Ao_Comando`.
- Coordenadas são relativas ao dono: `Group` e `Apps` transladam o mouse na descida. Teclas
  vão primeiro ao filho focado; o que sobrar vira Tab ou é oferecido aos irmãos (Alt).
- Fora de modal, a ordem é menu, linha de status, desktop.
- Com diálogo modal, menu e status não recebem nada, e `Executar_Dialogo` só retorna com
  `Cm_Ok`, `Cm_Cancelar` ou `Cm_Fechar`; qualquer outro comando é descartado.

### Posse de memória

- `Inserir` transfere a posse do filho ao grupo; `Remover` retira sem destruir.
- `Executar_Dialogo` retira o diálogo ao retornar, mas não o destrói: leia os campos e
  depois chame `Descartar`. Os ponteiros para os filhos ficam inválidos a partir daí.
- O último de `Filhos` fica por cima. Não reordene a lista enquanto a percorre (veja
  `Desktop.Tratar`).

### Textos

Tudo que vai para a tela é `Wide_Wide_String`. `~X~` marca a letra de atalho
(`"~S~air"`); use `Tamanho_Atalho` em vez de `'Length` para calcular largura.
