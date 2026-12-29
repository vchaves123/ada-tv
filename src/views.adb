with Ada.Unchecked_Deallocation;
with Ada.Wide_Wide_Characters.Handling; use Ada.Wide_Wide_Characters.Handling;

package body Views is

   function Pincel_Tela return Pincel is
     ((X0 => 0, Y0 => 0, Esq => 0, Topo => 0,
       Dir => Tela.Largura, Base => Tela.Altura, Focado => True));

   procedure Ponto (P : Pincel; X, Y : Integer; C : Wide_Wide_Character;
                    Frente, Fundo : Cor) is
      TX : constant Integer := P.X0 + X;
      TY : constant Integer := P.Y0 + Y;
   begin
      if TX >= P.Esq and then TX < P.Dir and then TY >= P.Topo and then TY < P.Base
      then
         Tela.Colocar (TX, TY, C, Frente, Fundo);
      end if;
   end Ponto;

   procedure Escrever (P : Pincel; X, Y : Integer; Texto : Wide_Wide_String;
                       Frente, Fundo : Cor) is
   begin
      for I in Texto'Range loop
         Ponto (P, X + I - Texto'First, Y, Texto (I), Frente, Fundo);
      end loop;
   end Escrever;

   procedure Preencher (P : Pincel; X, Y, L, A : Integer; C : Wide_Wide_Character;
                        Frente, Fundo : Cor) is
   begin
      for J in Y .. Y + A - 1 loop
         for I in X .. X + L - 1 loop
            Ponto (P, I, J, C, Frente, Fundo);
         end loop;
      end loop;
   end Preencher;

   procedure Escrever_Atalho (P : Pincel; X, Y : Integer; Texto : Wide_Wide_String;
                              Frente, Destaque, Fundo : Cor) is
      Col  : Integer := X;
      Alto : Boolean := False;
   begin
      for C of Texto loop
         if C = '~' then
            Alto := not Alto;
         else
            Ponto (P, Col, Y, C, (if Alto then Destaque else Frente), Fundo);
            Col := Col + 1;
         end if;
      end loop;
   end Escrever_Atalho;

   function Tamanho_Atalho (Texto : Wide_Wide_String) return Natural is
      N : Natural := 0;
   begin
      for C of Texto loop
         if C /= '~' then
            N := N + 1;
         end if;
      end loop;
      return N;
   end Tamanho_Atalho;

   function Atalho (Texto : Wide_Wide_String; Letra : Wide_Wide_Character) return Boolean
   is
   begin
      for I in Texto'First .. Texto'Last - 1 loop
         if Texto (I) = '~' then
            return To_Lower (Texto (I + 1)) = To_Lower (Letra);
         end if;
      end loop;
      return False;
   end Atalho;

   function Aceita_Foco (V : View) return Boolean is
      pragma Unreferenced (V);
   begin
      return False;
   end Aceita_Foco;

   function Contem (V : View'Class; X, Y : Integer) return Boolean is
     (X >= V.X and then X < V.X + V.L and then Y >= V.Y and then Y < V.Y + V.A);

   procedure Destruir (V : in out View_Access) is
      procedure Libera is new Ada.Unchecked_Deallocation (View'Class, View_Access);
   begin
      if V /= null then
         V.Liberar_Recursos;
         Libera (V);
      end if;
   end Destruir;

   overriding procedure Liberar_Recursos (G : in out Group) is
   begin
      for F of G.Filhos loop
         Destruir (F);
      end loop;
      G.Filhos.Clear;
      G.Atual := null;
      G.Captura := null;
   end Liberar_Recursos;

   overriding function Aceita_Foco (G : Group) return Boolean is
   begin
      return (for some F of G.Filhos => F.Aceita_Foco);
   end Aceita_Foco;

   procedure Inserir (G : in out Group'Class; Filho : access View'Class) is
      F : constant View_Access := View_Access (Filho);
   begin
      G.Filhos.Append (F);
      if G.Atual = null and then F.Aceita_Foco then
         G.Atual := F;
      end if;
   end Inserir;

   procedure Remover (G : in out Group'Class; Filho : access View'Class) is
      F : constant View_Access := View_Access (Filho);
      I : constant Listas.Extended_Index := G.Filhos.Find_Index (F);
   begin
      if I = Listas.No_Index then
         return;
      end if;
      G.Filhos.Delete (I);
      if G.Captura = F then
         G.Captura := null;
      end if;
      if G.Atual = F then
         G.Atual := null;
         for Outro of reverse G.Filhos loop
            if Outro.Aceita_Foco then
               G.Atual := Outro;
               exit;
            end if;
         end loop;
      end if;
   end Remover;

   procedure Focar_Proximo (G : in out Group'Class; Passo : Integer) is
      N : constant Natural := Natural (G.Filhos.Length);
      I : Integer;
   begin
      if N = 0 then
         return;
      end if;
      I := (if G.Atual = null then 0 else G.Filhos.Find_Index (G.Atual) - 1);
      for Tentativa in 1 .. N loop
         I := (I + Passo) mod N;
         declare
            F : constant View_Access := G.Filhos.Element (I + 1);
         begin
            if F.Aceita_Foco then
               G.Atual := F;
               return;
            end if;
         end;
      end loop;
   end Focar_Proximo;

   procedure Desenhar_Filho (G : Group'Class; P : Pincel; Filho : View_Access) is
      Q : Pincel;
   begin
      Q.X0 := P.X0 + Filho.X;
      Q.Y0 := P.Y0 + Filho.Y;
      Q.Esq  := Integer'Max (P.Esq, Q.X0);
      Q.Topo := Integer'Max (P.Topo, Q.Y0);
      Q.Dir  := Integer'Min (P.Dir, Q.X0 + Filho.L);
      Q.Base := Integer'Min (P.Base, Q.Y0 + Filho.A);
      Q.Focado := P.Focado and then G.Atual = Filho;
      Filho.Desenhar (Q);
   end Desenhar_Filho;

   overriding procedure Desenhar (G : in out Group; P : Pincel) is
   begin
      for F of G.Filhos loop
         Desenhar_Filho (G, P, F);
      end loop;
   end Desenhar;

   --  Entrega um evento de mouse ao filho, em coordenadas dele.
   procedure Entregar (F : View_Access; E : in out Evento) is
      DX : constant Integer := F.X;
      DY : constant Integer := F.Y;
   begin
      E.X := E.X - DX;
      E.Y := E.Y - DY;
      F.Tratar (E);
      E.X := E.X + DX;
      E.Y := E.Y + DY;
   end Entregar;

   overriding procedure Tratar (G : in out Group; E : in out Evento) is
   begin
      case E.Tipo is
         when Mouse_Baixo =>
            G.Captura := null;
            for F of reverse G.Filhos loop
               if Contem (F.all, E.X, E.Y) then
                  G.Captura := F;
                  exit;
               end if;
            end loop;
            if G.Captura /= null then
               if G.Captura.Aceita_Foco then
                  G.Atual := G.Captura;
               end if;
               Entregar (G.Captura, E);
            end if;

         when Mouse_Arrasta | Mouse_Solta =>
            if G.Captura /= null then
               declare
                  F : constant View_Access := G.Captura;
               begin
                  if E.Tipo = Mouse_Solta then
                     G.Captura := null;
                  end if;
                  Entregar (F, E);
               end;
            end if;

         when Tecla =>
            if G.Atual /= null then
               G.Atual.Tratar (E);
            end if;
            if E.Tipo = Tecla then
               if E.Tecla in Tab | Volta_Tab then
                  Focar_Proximo (G, (if E.Tecla = Tab then 1 else -1));
                  E.Tipo := Nenhum;
               elsif E.Alt then
                  --  atalho Alt+letra: oferece aos outros filhos
                  for F of G.Filhos loop
                     if F /= G.Atual then
                        F.Tratar (E);
                        if E.Tipo /= Tecla then
                           if F.Aceita_Foco then
                              G.Atual := F;
                           end if;
                           exit;
                        end if;
                     end if;
                  end loop;
               end if;
            end if;

         when others =>
            null;
      end case;
   end Tratar;

end Views;
