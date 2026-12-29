with Controls;

package body Windows is

   overriding procedure Desenhar (W : in out Window; P : Pincel) is
      T      : constant Wide_Wide_String := " " & To_Wide_Wide_String (W.Titulo) & " ";
      Borda  : constant Cor := (if P.Focado then Branco else Cinza);
      H      : constant Wide_Wide_String := (if P.Focado then "═" else "─");
      V      : constant Wide_Wide_String := (if P.Focado then "║" else "│");
   begin
      Preencher (P, 0, 0, W.L, W.A, ' ', Preto, Cinza_Claro);
      for I in 1 .. W.L - 2 loop
         Escrever (P, I, 0, H, Borda, Cinza_Claro);
         Escrever (P, I, W.A - 1, H, Borda, Cinza_Claro);
      end loop;
      for J in 1 .. W.A - 2 loop
         Escrever (P, 0, J, V, Borda, Cinza_Claro);
         Escrever (P, W.L - 1, J, V, Borda, Cinza_Claro);
      end loop;
      Escrever (P, 0, 0, (if P.Focado then "╔" else "┌"), Borda, Cinza_Claro);
      Escrever (P, W.L - 1, 0, (if P.Focado then "╗" else "┐"), Borda, Cinza_Claro);
      Escrever (P, 0, W.A - 1, (if P.Focado then "╚" else "└"), Borda, Cinza_Claro);
      Escrever (P, W.L - 1, W.A - 1, (if P.Focado then "╝" else "┘"), Borda, Cinza_Claro);
      Escrever (P, 2, 0, "[■]", Borda, Cinza_Claro);
      Escrever (P, Integer'Max (6, (W.L - T'Length) / 2), 0, T, Borda, Cinza_Claro);
      Desenhar (Group (W), P);
   end Desenhar;

   overriding procedure Tratar (W : in out Window; E : in out Evento) is
   begin
      if E.Tipo = Mouse_Baixo and then E.Y = 0 then
         if E.X in 2 .. 4 then
            E := (Tipo => Comando, Comando => Cm_Fechar, others => <>);
         else
            W.Arrastando := True;
            W.Pega_X := E.X;
            W.Pega_Y := E.Y;
            E.Tipo := Nenhum;
         end if;
      elsif W.Arrastando and then E.Tipo in Mouse_Arrasta | Mouse_Solta then
         W.X := W.X + E.X - W.Pega_X;
         W.Y := W.Y + E.Y - W.Pega_Y;
         W.Arrastando := E.Tipo /= Mouse_Solta;
         E.Tipo := Nenhum;
      else
         Tratar (Group (W), E);
      end if;
   end Tratar;

   --  uma janela pode receber o foco mesmo sem controles
   overriding function Aceita_Foco (W : Window) return Boolean is
      pragma Unreferenced (W);
   begin
      return True;
   end Aceita_Foco;

   function Nova_Janela (X, Y : Integer; L, A : Positive; Titulo : Wide_Wide_String)
     return Window_Access is
   begin
      return W : constant Window_Access := new Window do
         W.X := X; W.Y := Y; W.L := L; W.A := A;
         W.Titulo := To_Unbounded_Wide_Wide_String (Titulo);
      end return;
   end Nova_Janela;

   overriding procedure Tratar (D : in out Dialog; E : in out Evento) is
   begin
      Tratar (Window (D), E);
      if E.Tipo /= Tecla then
         return;
      end if;
      if E.Tecla = Esc then
         E := (Tipo => Comando, Comando => Cm_Cancelar, others => <>);
      elsif E.Tecla = Enter then
         for F of D.Filhos loop
            if F.all in Controls.Button'Class
              and then Controls.Button (F.all).Padrao
            then
               E := (Tipo => Comando, Comando => Controls.Button (F.all).Comando,
                     others => <>);
               exit;
            end if;
         end loop;
      end if;
   end Tratar;

   function Novo_Dialogo (X, Y : Integer; L, A : Positive; Titulo : Wide_Wide_String)
     return Dialog_Access is
   begin
      return D : constant Dialog_Access := new Dialog do
         D.X := X; D.Y := Y; D.L := L; D.A := A;
         D.Titulo := To_Unbounded_Wide_Wide_String (Titulo);
      end return;
   end Novo_Dialogo;

   overriding procedure Desenhar (D : in out Desktop; P : Pincel) is
   begin
      Preencher (P, 0, 0, D.L, D.A, '░', Cinza_Claro, Azul);
      Desenhar (Group (D), P);
   end Desenhar;

   procedure Trazer_Para_Frente (D : in out Desktop; F : View_Access) is
   begin
      D.Filhos.Delete (D.Filhos.Find_Index (F));
      D.Filhos.Append (F);
      D.Atual := F;
   end Trazer_Para_Frente;

   overriding procedure Tratar (D : in out Desktop; E : in out Evento) is
   begin
      if E.Tipo = Mouse_Baixo then
         declare
            Alvo : View_Access;
         begin
            for F of reverse D.Filhos loop
               if Contem (F.all, E.X, E.Y) then
                  Alvo := F;
                  exit;
               end if;
            end loop;
            --  so reordena depois de terminar de percorrer a lista
            if Alvo /= null then
               Trazer_Para_Frente (D, Alvo);
            end if;
         end;
      elsif E.Tipo = Tecla and then E.Tecla = F6 and then not D.Filhos.Is_Empty then
         Trazer_Para_Frente (D, D.Filhos.First_Element);
         E.Tipo := Nenhum;
         return;
      end if;
      Tratar (Group (D), E);
      --  o titulo nunca sai da area visivel
      for F of D.Filhos loop
         F.X := Integer'Max (6 - F.L, Integer'Min (F.X, D.L - 6));
         F.Y := Integer'Max (0, Integer'Min (F.Y, D.A - 1));
      end loop;
   end Tratar;

end Windows;
