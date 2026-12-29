with Ada.Wide_Wide_Characters.Handling; use Ada.Wide_Wide_Characters.Handling;

package body Menus is

   function Titulo (M : Menu_Bar; I : Positive) return Wide_Wide_String is
     (To_Wide_Wide_String (M.Menus (I).Titulo));

   function Coluna (M : Menu_Bar; I : Positive) return Natural is
      C : Natural := 1;
   begin
      for J in 1 .. I - 1 loop
         C := C + Tamanho_Atalho (Titulo (M, J)) + 2;
      end loop;
      return C;
   end Coluna;

   function Largura_Menu (M : Menu_Bar) return Positive is
      L : Positive := 12;
   begin
      for I of M.Menus (M.Aberto).Itens loop
         L := Positive'Max (L, Tamanho_Atalho (To_Wide_Wide_String (I.Texto)) + 4);
      end loop;
      return L;
   end Largura_Menu;

   overriding procedure Desenhar (M : in out Menu_Bar; P : Pincel) is
   begin
      Preencher (P, 0, 0, M.L, 1, ' ', Preto, Cinza_Claro);
      for I in 1 .. Natural (M.Menus.Length) loop
         declare
            Fundo : constant Cor := (if I = M.Aberto then Verde else Cinza_Claro);
         begin
            Escrever_Atalho (P, Coluna (M, I), 0, " " & Titulo (M, I) & " ",
                             Preto, Vermelho, Fundo);
         end;
      end loop;
      if M.Aberto = 0 then
         return;
      end if;
      declare
         X : constant Natural := Coluna (M, M.Aberto);
         L : constant Positive := Largura_Menu (M);
         N : constant Natural := Natural (M.Menus (M.Aberto).Itens.Length);
      begin
         Preencher (P, X, 1, L, N + 2, ' ', Preto, Cinza_Claro);
         Escrever (P, X, 1, "┌" & (1 .. L - 2 => '─') & "┐", Preto, Cinza_Claro);
         Escrever (P, X, N + 2, "└" & (1 .. L - 2 => '─') & "┘", Preto, Cinza_Claro);
         for I in 1 .. N loop
            declare
               Fundo : constant Cor := (if I = M.Item then Verde else Cinza_Claro);
            begin
               Escrever (P, X, I + 1, "│", Preto, Cinza_Claro);
               Preencher (P, X + 1, I + 1, L - 2, 1, ' ', Preto, Fundo);
               Escrever_Atalho
                 (P, X + 2, I + 1,
                  To_Wide_Wide_String (M.Menus (M.Aberto).Itens (I).Texto),
                  Preto, Vermelho, Fundo);
               Escrever (P, X + L - 1, I + 1, "│", Preto, Cinza_Claro);
            end;
         end loop;
      end;
   end Desenhar;

   procedure Abrir (M : in out Menu_Bar; I : Positive) is
   begin
      M.Aberto := I;
      M.Item := 1;
   end Abrir;

   procedure Escolher (M : in out Menu_Bar; E : in out Evento) is
      Cmd : constant Natural := M.Menus (M.Aberto).Itens (M.Item).Comando;
   begin
      M.Aberto := 0;
      E := (Tipo => Comando, Comando => Cmd, others => <>);
   end Escolher;

   overriding procedure Tratar (M : in out Menu_Bar; E : in out Evento) is
      Total : constant Natural := Natural (M.Menus.Length);
   begin
      if Total = 0 then
         return;
      end if;

      if E.Tipo in Mouse_Baixo | Mouse_Arrasta | Mouse_Solta then
         if E.Y = 0 then
            for I in 1 .. Total loop
               if E.X in Coluna (M, I) ..
                         Coluna (M, I) + Tamanho_Atalho (Titulo (M, I)) + 1
                 and then E.Tipo /= Mouse_Solta
                 and then M.Aberto /= I
               then
                  Abrir (M, I);
               end if;
            end loop;
            E.Tipo := Nenhum;
         elsif M.Aberto > 0 then
            if E.X in Coluna (M, M.Aberto) ..
                      Coluna (M, M.Aberto) + Largura_Menu (M) - 1
              and then E.Y - 1 in 1 .. Natural (M.Menus (M.Aberto).Itens.Length)
            then
               M.Item := E.Y - 1;
               if E.Tipo = Mouse_Solta then
                  Escolher (M, E);
                  return;
               end if;
            elsif E.Tipo = Mouse_Baixo then
               M.Aberto := 0;    --  clique fora fecha
            end if;
            E.Tipo := Nenhum;
         end if;

      elsif E.Tipo = Tecla then
         if E.Alt then
            for I in 1 .. Total loop
               if Atalho (Titulo (M, I), E.Letra) then
                  Abrir (M, I);
                  E.Tipo := Nenhum;
                  return;
               end if;
            end loop;
         elsif M.Aberto = 0 then
            if E.Tecla = F10 then
               Abrir (M, 1);
               E.Tipo := Nenhum;
            end if;
         else
            declare
               Itens : constant Itens_Menu.Vector := M.Menus (M.Aberto).Itens;
               N     : constant Natural := Natural (Itens.Length);
            begin
               case E.Tecla is
                  when Esc | F10 => M.Aberto := 0;
                  when Esquerda =>
                     Abrir (M, (if M.Aberto = 1 then Total else M.Aberto - 1));
                  when Direita =>
                     Abrir (M, (if M.Aberto = Total then 1 else M.Aberto + 1));
                  when Cima  => M.Item := (if M.Item = 1 then N else M.Item - 1);
                  when Baixo => M.Item := (if M.Item >= N then 1 else M.Item + 1);
                  when Enter =>
                     if N > 0 then
                        Escolher (M, E);
                        return;
                     end if;
                  when Caractere =>
                     for I in 1 .. N loop
                        if Atalho (To_Wide_Wide_String (Itens (I).Texto), E.Letra) then
                           M.Item := I;
                           Escolher (M, E);
                           return;
                        end if;
                     end loop;
                  when others => null;
               end case;
               E.Tipo := Nenhum;   --  menu aberto consome o teclado
            end;
         end if;
      end if;
   end Tratar;

   procedure Novo_Menu (M : in out Menu_Bar; Titulo : Wide_Wide_String) is
   begin
      M.Menus.Append ((Titulo => To_Unbounded_Wide_Wide_String (Titulo),
                       Itens  => Itens_Menu.Empty_Vector));
   end Novo_Menu;

   procedure Novo_Item (M : in out Menu_Bar; Texto : Wide_Wide_String;
                        Comando : Natural) is
      Ultimo : Submenu := M.Menus.Last_Element;
   begin
      Ultimo.Itens.Append ((To_Unbounded_Wide_Wide_String (Texto), Comando));
      M.Menus.Replace_Element (M.Menus.Last_Index, Ultimo);
   end Novo_Item;

   overriding procedure Desenhar (S : in out Status_Line; P : Pincel) is
      Col : Natural := 1;
   begin
      Preencher (P, 0, 0, S.L, 1, ' ', Preto, Cinza_Claro);
      for I of S.Itens loop
         Escrever_Atalho (P, Col, 0, To_Wide_Wide_String (I.Texto),
                          Preto, Vermelho, Cinza_Claro);
         Col := Col + Tamanho_Atalho (To_Wide_Wide_String (I.Texto)) + 3;
      end loop;
   end Desenhar;

   --  Recebe coordenadas da tela no X; o Y ja foi conferido por quem chama.
   overriding procedure Tratar (S : in out Status_Line; E : in out Evento) is
      Col : Natural := 1;
   begin
      for I of S.Itens loop
         declare
            N : constant Natural := Tamanho_Atalho (To_Wide_Wide_String (I.Texto));
         begin
            if (E.Tipo = Mouse_Baixo and then E.X in Col .. Col + N - 1)
              or else
                (E.Tipo = Tecla and then E.Alt = I.Alt
                 and then ((not I.Alt and then I.Tecla /= Desconhecida
                            and then E.Tecla = I.Tecla)
                           or else (I.Alt and then To_Lower (E.Letra) = I.Letra)))
            then
               E := (Tipo => Comando, Comando => I.Comando, others => <>);
               return;
            end if;
            Col := Col + N + 3;
         end;
      end loop;
   end Tratar;

   procedure Novo_Atalho (S : in out Status_Line; Texto : Wide_Wide_String;
                          Comando : Natural; Tecla : Tipo_Tecla := Desconhecida;
                          Alt : Boolean := False; Letra : Wide_Wide_Character := ' ') is
   begin
      S.Itens.Append ((To_Unbounded_Wide_Wide_String (Texto), Alt, Tecla,
                       To_Lower (Letra), Comando));
   end Novo_Atalho;

end Menus;
