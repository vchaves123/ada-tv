--  Base dos objetos visuais: View (TView) e Group (TGroup).
with Ada.Containers.Vectors;
with Tela; use Tela;

package Views is

   Cm_Sair     : constant := 1;
   Cm_Ok       : constant := 2;
   Cm_Cancelar : constant := 3;
   Cm_Fechar   : constant := 4;
   Cm_Usuario  : constant := 100;   --  comandos da aplicacao comecam aqui

   --  Onde desenhar: origem da view na tela, recorte e se ela tem o foco.
   type Pincel is record
      X0, Y0                     : Integer := 0;
      Esq, Topo, Dir, Base       : Integer := 0;   --  Dir e Base exclusivos
      Focado                     : Boolean := True;
   end record;

   function Pincel_Tela return Pincel;
   procedure Escrever (P : Pincel; X, Y : Integer; Texto : Wide_Wide_String;
                       Frente, Fundo : Cor);
   procedure Preencher (P : Pincel; X, Y, L, A : Integer; C : Wide_Wide_Character;
                        Frente, Fundo : Cor);
   --  Escreve "~S~air": o trecho entre ~ sai na cor de destaque.
   procedure Escrever_Atalho (P : Pincel; X, Y : Integer; Texto : Wide_Wide_String;
                              Frente, Destaque, Fundo : Cor);
   function Tamanho_Atalho (Texto : Wide_Wide_String) return Natural;
   function Atalho (Texto : Wide_Wide_String; Letra : Wide_Wide_Character) return Boolean;

   type View is tagged record
      X, Y : Integer := 0;     --  relativo ao dono
      L, A : Natural := 0;
   end record;

   type View_Access is access all View'Class;

   procedure Desenhar (V : in out View; P : Pincel) is null;
   --  Quem consome o evento muda E.Tipo para Nenhum ou o troca por um Comando.
   procedure Tratar (V : in out View; E : in out Evento) is null;
   function Aceita_Foco (V : View) return Boolean;
   procedure Liberar_Recursos (V : in out View) is null;

   function Contem (V : View'Class; X, Y : Integer) return Boolean;
   procedure Destruir (V : in out View_Access);

   package Listas is new Ada.Containers.Vectors (Positive, View_Access);

   type Group is new View with record
      Filhos  : Listas.Vector;           --  o ultimo fica por cima
      Atual   : View_Access;             --  filho com o foco
      Captura : View_Access;             --  filho que recebe o arrasto
   end record;

   overriding procedure Desenhar (G : in out Group; P : Pincel);
   overriding procedure Tratar (G : in out Group; E : in out Evento);
   overriding function Aceita_Foco (G : Group) return Boolean;
   overriding procedure Liberar_Recursos (G : in out Group);

   --  O grupo passa a ser dono do filho.
   procedure Inserir (G : in out Group'Class; Filho : access View'Class);
   --  Retira sem destruir.
   procedure Remover (G : in out Group'Class; Filho : access View'Class);
   procedure Focar_Proximo (G : in out Group'Class; Passo : Integer);
   procedure Desenhar_Filho (G : Group'Class; P : Pincel; Filho : View_Access);

end Views;
