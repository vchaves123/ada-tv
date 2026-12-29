--  TWindow, TDialog e TDeskTop.
with Ada.Strings.Wide_Wide_Unbounded; use Ada.Strings.Wide_Wide_Unbounded;
with Tela;  use Tela;
with Views; use Views;

package Windows is

   type Window is new Group with record
      Titulo             : Unbounded_Wide_Wide_String;
      Arrastando         : Boolean := False;
      Pega_X             : Integer := 0;
      Pega_Y             : Integer := 0;
   end record;
   type Window_Access is access all Window'Class;
   overriding procedure Desenhar (W : in out Window; P : Pincel);
   overriding procedure Tratar (W : in out Window; E : in out Evento);
   overriding function Aceita_Foco (W : Window) return Boolean;
   function Nova_Janela (X, Y : Integer; L, A : Positive; Titulo : Wide_Wide_String)
     return Window_Access;

   --  Janela em que Enter aciona o botao padrao e Esc cancela.
   type Dialog is new Window with null record;
   type Dialog_Access is access all Dialog'Class;
   overriding procedure Tratar (D : in out Dialog; E : in out Evento);
   function Novo_Dialogo (X, Y : Integer; L, A : Positive; Titulo : Wide_Wide_String)
     return Dialog_Access;

   type Desktop is new Group with null record;
   type Desktop_Access is access all Desktop'Class;
   overriding procedure Desenhar (D : in out Desktop; P : Pincel);
   overriding procedure Tratar (D : in out Desktop; E : in out Evento);

end Windows;
