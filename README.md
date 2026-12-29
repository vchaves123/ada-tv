# Biblioteca de objetos em modo texto (Ada)

Escrita do zero, seguindo o modelo publico do Turbo Vision.

## Compilar e rodar

    gprbuild -p -P tv.gpr
    ./bin/texto/demo

Precisa de GNAT, gprbuild e um terminal UTF-8 com suporte a mouse (formato SGR).

## Teclas

F2 novo cadastro, F10 menu, F6 proxima janela, Tab/Shift-Tab troca o campo,
Alt+letra aciona atalho, Enter/Esc confirma ou cancela o dialogo, Alt-X sai.

## Objetos

| Turbo Vision             | Aqui                                  |
|--------------------------|---------------------------------------|
| TView, TGroup            | Views.View, Views.Group               |
| TWindow, TDialog         | Windows.Window, Windows.Dialog        |
| TDeskTop                 | Windows.Desktop                       |
| TStaticText, TButton     | Controls.Static_Text, Controls.Button |
| TInputLine               | Controls.Input_Line                   |
| TCheckBoxes              | Controls.Check_Boxes (ate 30 itens)   |
| TRadioButtons            | Controls.Radio_Buttons                |
| TListBox                 | Controls.List_Box                     |
| TMenuBar, TStatusLine    | Menus.Menu_Bar, Menus.Status_Line     |
| TApplication             | Apps.Application                      |

## Ainda nao tem

TScrollBar e TScroller separados, editor/memo, THistory, submenus aninhados,
redimensionar janelas, botao direito e roda do mouse, backend grafico.

## Testado

Linux (x86_64, GNAT 13.3), dentro do tmux, com teclado e mouse simulados.
Nao testado no NetBSD.
