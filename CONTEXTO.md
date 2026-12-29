# Contexto do projeto (para continuar em outra sessao)

## Objetivo
Biblioteca em Ada no modelo do Turbo Vision, com modo texto e, depois, modo grafico.

## Decisoes
- Modo grafico: avaliar FLTK (testar antes o binding FLTKAda).
- Ideia: um executavel so, que escolhe grafico ou texto em tempo de execucao.
- Depois: instalador minimo para NetBSD (detecta EFI ou BIOS) e configurador
  no primeiro boot.  O instalador fica para mais tarde, por partes.

## Estado
- Modo texto pronto e testado no Linux (ver README.md).  Nao testado no NetBSD.

## Proximo passo
Compilar e testar em uma maquina virtual antes de acrescentar mais objetos.
