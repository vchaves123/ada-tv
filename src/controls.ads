--  Controles de dialogo: TStaticText, TButton, TInputLine, TCheckBoxes,
--  TRadioButtons e TListBox.
with Ada.Containers.Indefinite_Vectors;
with Ada.Strings.Wide_Wide_Unbounded; use Ada.Strings.Wide_Wide_Unbounded;
with Tela;  use Tela;
with Views; use Views;

package Controls is

   package Textos is new Ada.Containers.Indefinite_Vectors (Positive, Wide_Wide_String);

   type Static_Text is new View with record
      Texto : Unbounded_Wide_Wide_String;
   end record;
   type Static_Text_Access is access all Static_Text'Class;
   overriding procedure Desenhar (V : in out Static_Text; P : Pincel);
   function Novo_Texto (X, Y : Integer; Texto : Wide_Wide_String)
     return Static_Text_Access;

   type Button is new View with record
      Titulo      : Unbounded_Wide_Wide_String;
      Comando     : Natural := 0;
      Padrao      : Boolean := False;   --  acionado por Enter no dialogo
      Pressionado : Boolean := False;
   end record;
   type Button_Access is access all Button'Class;
   overriding procedure Desenhar (V : in out Button; P : Pincel);
   overriding procedure Tratar (V : in out Button; E : in out Evento);
   overriding function Aceita_Foco (V : Button) return Boolean;
   function Novo_Botao (X, Y : Integer; Titulo : Wide_Wide_String;
                        Comando : Natural; Padrao : Boolean := False)
     return Button_Access;

   type Input_Line is new View with record
      Texto    : Unbounded_Wide_Wide_String;
      Cursor   : Natural := 0;
      Primeiro : Natural := 0;          --  rolagem horizontal
      Maximo   : Positive := 255;
      Senha    : Boolean := False;
   end record;
   type Input_Access is access all Input_Line'Class;
   overriding procedure Desenhar (V : in out Input_Line; P : Pincel);
   overriding procedure Tratar (V : in out Input_Line; E : in out Evento);
   overriding function Aceita_Foco (V : Input_Line) return Boolean;
   function Nova_Entrada (X, Y : Integer; Largura : Positive;
                          Maximo : Positive := 255; Senha : Boolean := False)
     return Input_Access;
   function Valor (V : Input_Line'Class) return Wide_Wide_String;
   procedure Definir (V : in out Input_Line'Class; Texto : Wide_Wide_String);

   --  Base de CheckBoxes e RadioButtons (TCluster).
   type Cluster is abstract new View with record
      Itens    : Textos.Vector;
      Item     : Positive := 1;         --  item sob o cursor
      Marcados : Natural := 0;          --  bits (caixas) ou indice (radio)
   end record;
   function Marcado (V : Cluster; I : Positive) return Boolean is abstract;
   procedure Alternar (V : in out Cluster; I : Positive) is abstract;
   function Marca (V : Cluster; I : Positive) return Wide_Wide_String is abstract;
   overriding procedure Desenhar (V : in out Cluster; P : Pincel);
   overriding procedure Tratar (V : in out Cluster; E : in out Evento);
   overriding function Aceita_Foco (V : Cluster) return Boolean;

   type Check_Boxes is new Cluster with null record;   --  ate 30 itens
   type Check_Access is access all Check_Boxes'Class;
   overriding function Marcado (V : Check_Boxes; I : Positive) return Boolean;
   overriding procedure Alternar (V : in out Check_Boxes; I : Positive);
   overriding function Marca (V : Check_Boxes; I : Positive) return Wide_Wide_String;
   function Novas_Caixas (X, Y : Integer; Largura : Positive; Itens : Textos.Vector)
     return Check_Access;

   type Radio_Buttons is new Cluster with null record;
   type Radio_Access is access all Radio_Buttons'Class;
   overriding function Marcado (V : Radio_Buttons; I : Positive) return Boolean;
   overriding procedure Alternar (V : in out Radio_Buttons; I : Positive);
   overriding function Marca (V : Radio_Buttons; I : Positive) return Wide_Wide_String;
   function Novos_Radios (X, Y : Integer; Largura : Positive; Itens : Textos.Vector)
     return Radio_Access;
   function Escolhido (V : Radio_Buttons'Class) return Positive;

   type List_Box is new View with record
      Itens : Textos.Vector;
      Item  : Positive := 1;
      Topo  : Positive := 1;
   end record;
   type List_Access is access all List_Box'Class;
   overriding procedure Desenhar (V : in out List_Box; P : Pincel);
   overriding procedure Tratar (V : in out List_Box; E : in out Evento);
   overriding function Aceita_Foco (V : List_Box) return Boolean;
   function Nova_Lista (X, Y : Integer; Largura, Altura : Positive;
                        Itens : Textos.Vector) return List_Access;

end Controls;
