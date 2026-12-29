--  TMenuBar e TStatusLine.
with Ada.Containers.Vectors;
with Ada.Strings.Wide_Wide_Unbounded; use Ada.Strings.Wide_Wide_Unbounded;
with Tela;  use Tela;
with Views; use Views;

package Menus is

   type Item_Menu is record
      Texto   : Unbounded_Wide_Wide_String;
      Comando : Natural;
   end record;
   package Itens_Menu is new Ada.Containers.Vectors (Positive, Item_Menu);

   type Submenu is record
      Titulo : Unbounded_Wide_Wide_String;
      Itens  : Itens_Menu.Vector;
   end record;
   package Submenus is new Ada.Containers.Vectors (Positive, Submenu);

   type Menu_Bar is new View with record
      Menus  : Submenus.Vector;
      Aberto : Natural := 0;     --  0 = fechado
      Item   : Positive := 1;
   end record;
   overriding procedure Desenhar (M : in out Menu_Bar; P : Pincel);
   overriding procedure Tratar (M : in out Menu_Bar; E : in out Evento);
   procedure Novo_Menu (M : in out Menu_Bar; Titulo : Wide_Wide_String);
   --  acrescenta ao ultimo menu criado
   procedure Novo_Item (M : in out Menu_Bar; Texto : Wide_Wide_String;
                        Comando : Natural);

   type Item_Status is record
      Texto   : Unbounded_Wide_Wide_String;
      Alt     : Boolean;
      Tecla   : Tipo_Tecla;
      Letra   : Wide_Wide_Character;
      Comando : Natural;
   end record;
   package Itens_Status is new Ada.Containers.Vectors (Positive, Item_Status);

   type Status_Line is new View with record
      Itens : Itens_Status.Vector;
   end record;
   overriding procedure Desenhar (S : in out Status_Line; P : Pincel);
   overriding procedure Tratar (S : in out Status_Line; E : in out Evento);
   procedure Novo_Atalho (S : in out Status_Line; Texto : Wide_Wide_String;
                          Comando : Natural; Tecla : Tipo_Tecla := Desconhecida;
                          Alt : Boolean := False; Letra : Wide_Wide_Character := ' ');

end Menus;
