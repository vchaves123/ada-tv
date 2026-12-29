package body Controls is

   overriding procedure Desenhar (V : in out Static_Text; P : Pincel) is
   begin
      Escrever (P, 0, 0, To_Wide_Wide_String (V.Texto), Preto, Cinza_Claro);
   end Desenhar;

   function Novo_Texto (X, Y : Integer; Texto : Wide_Wide_String)
     return Static_Text_Access is
   begin
      return new Static_Text'(X => X, Y => Y, L => Texto'Length, A => 1,
                              Texto => To_Unbounded_Wide_Wide_String (Texto));
   end Novo_Texto;

   --  Button ---------------------------------------------------------------

   overriding procedure Desenhar (V : in out Button; P : Pincel) is
      T     : constant Wide_Wide_String := To_Wide_Wide_String (V.Titulo);
      Frente : constant Cor :=
        (if P.Focado then Branco elsif V.Padrao then Ciano_Claro else Preto);
      Desl  : constant Natural := (if V.Pressionado then 1 else 0);
      Largo : constant Natural := V.L - 1;
   begin
      Preencher (P, Desl, 0, Largo, 1, ' ', Frente, Verde);
      Escrever_Atalho (P, Desl + (Largo - Tamanho_Atalho (T)) / 2, 0, T,
                       Frente, Amarelo, Verde);
      if not V.Pressionado then
         Escrever (P, Largo, 0, "▄", Preto, Cinza_Claro);
         Preencher (P, 1, 1, Largo, 1, '▀', Preto, Cinza_Claro);
      end if;
   end Desenhar;

   procedure Acionar (V : Button; E : in out Evento) is
   begin
      E := (Tipo => Comando, Comando => V.Comando, others => <>);
   end Acionar;

   overriding procedure Tratar (V : in out Button; E : in out Evento) is
      Dentro : constant Boolean := E.X in 0 .. V.L - 1 and then E.Y = 0;
   begin
      case E.Tipo is
         when Mouse_Baixo | Mouse_Arrasta =>
            V.Pressionado := Dentro;
            E.Tipo := Nenhum;
         when Mouse_Solta =>
            --  so dispara se soltar ainda sobre o botao
            if V.Pressionado and then Dentro then
               Acionar (V, E);
            end if;
            V.Pressionado := False;
         when Tecla =>
            if (E.Alt and then Atalho (To_Wide_Wide_String (V.Titulo), E.Letra))
              or else (not E.Alt and then
                       (E.Tecla = Enter
                        or else (E.Tecla = Caractere and then E.Letra = ' ')))
            then
               --  Enter e espaco so chegam aqui se o botao tem o foco
               Acionar (V, E);
            end if;
         when others => null;
      end case;
   end Tratar;

   overriding function Aceita_Foco (V : Button) return Boolean is
      pragma Unreferenced (V);
   begin
      return True;
   end Aceita_Foco;

   function Novo_Botao (X, Y : Integer; Titulo : Wide_Wide_String;
                        Comando : Natural; Padrao : Boolean := False)
     return Button_Access is
   begin
      return new Button'(X => X, Y => Y,
                         L => Natural'Max (10, Tamanho_Atalho (Titulo) + 5), A => 2,
                         Titulo => To_Unbounded_Wide_Wide_String (Titulo),
                         Comando => Comando, Padrao => Padrao, Pressionado => False);
   end Novo_Botao;

   --  Input_Line -----------------------------------------------------------

   overriding procedure Desenhar (V : in out Input_Line; P : Pincel) is
      T : constant Wide_Wide_String := To_Wide_Wide_String (V.Texto);
      C : Wide_Wide_Character;
   begin
      if V.Cursor < V.Primeiro then
         V.Primeiro := V.Cursor;
      elsif V.Cursor >= V.Primeiro + V.L then
         V.Primeiro := V.Cursor - V.L + 1;
      end if;
      for Col in 0 .. V.L - 1 loop
         declare
            I : constant Natural := V.Primeiro + Col;
         begin
            C := (if I >= T'Length then ' ' elsif V.Senha then '*'
                  else T (T'First + I));
            if P.Focado and then I = V.Cursor then
               Escrever (P, Col, 0, (1 => C), Azul, Branco);
            else
               Escrever (P, Col, 0, (1 => C), Branco, Azul);
            end if;
         end;
      end loop;
   end Desenhar;

   overriding procedure Tratar (V : in out Input_Line; E : in out Evento) is
      N : constant Natural := Length (V.Texto);
   begin
      if E.Tipo = Mouse_Baixo then
         V.Cursor := Natural'Min (N, V.Primeiro + Natural'Max (0, E.X));
         E.Tipo := Nenhum;
         return;
      elsif E.Tipo /= Tecla or else E.Alt then
         return;
      end if;
      case E.Tecla is
         when Caractere =>
            if N < V.Maximo then
               Insert (V.Texto, V.Cursor + 1, (1 => E.Letra));
               V.Cursor := V.Cursor + 1;
            end if;
         when Apaga =>
            if V.Cursor > 0 then
               Delete (V.Texto, V.Cursor, V.Cursor);
               V.Cursor := V.Cursor - 1;
            end if;
         when Delete =>
            if V.Cursor < N then
               Delete (V.Texto, V.Cursor + 1, V.Cursor + 1);
            end if;
         when Esquerda => V.Cursor := Integer'Max (0, V.Cursor - 1);
         when Direita  => V.Cursor := Natural'Min (N, V.Cursor + 1);
         when Inicio   => V.Cursor := 0;
         when Fim      => V.Cursor := N;
         when others   => return;
      end case;
      E.Tipo := Nenhum;
   end Tratar;

   overriding function Aceita_Foco (V : Input_Line) return Boolean is
      pragma Unreferenced (V);
   begin
      return True;
   end Aceita_Foco;

   function Nova_Entrada (X, Y : Integer; Largura : Positive;
                          Maximo : Positive := 255; Senha : Boolean := False)
     return Input_Access is
   begin
      return new Input_Line'(X => X, Y => Y, L => Largura, A => 1,
                             Texto => Null_Unbounded_Wide_Wide_String,
                             Cursor => 0, Primeiro => 0, Maximo => Maximo,
                             Senha => Senha);
   end Nova_Entrada;

   function Valor (V : Input_Line'Class) return Wide_Wide_String is
     (To_Wide_Wide_String (V.Texto));

   procedure Definir (V : in out Input_Line'Class; Texto : Wide_Wide_String) is
      N : constant Natural := Natural'Min (Texto'Length, V.Maximo);
   begin
      V.Texto := To_Unbounded_Wide_Wide_String (Texto (Texto'First .. Texto'First + N - 1));
      V.Cursor := N;
      V.Primeiro := 0;
   end Definir;

   --  Cluster --------------------------------------------------------------

   overriding procedure Desenhar (V : in out Cluster; P : Pincel) is
      Me : Cluster'Class renames Cluster'Class (V);
   begin
      Preencher (P, 0, 0, V.L, V.A, ' ', Preto, Ciano);
      for I in 1 .. Natural (V.Itens.Length) loop
         declare
            F : constant Cor := (if P.Focado and then I = V.Item then Branco else Preto);
         begin
            Escrever (P, 1, I - 1, Me.Marca (I), F, Ciano);
            Escrever_Atalho (P, 5, I - 1, V.Itens (I), F, Amarelo, Ciano);
         end;
      end loop;
   end Desenhar;

   overriding procedure Tratar (V : in out Cluster; E : in out Evento) is
      Me : Cluster'Class renames Cluster'Class (V);
      N  : constant Natural := Natural (V.Itens.Length);
   begin
      if E.Tipo = Mouse_Baixo then
         if E.Y in 0 .. N - 1 then
            V.Item := E.Y + 1;
            Me.Alternar (V.Item);
         end if;
         E.Tipo := Nenhum;
      elsif E.Tipo = Tecla and then E.Alt then
         for I in 1 .. N loop
            if Atalho (V.Itens (I), E.Letra) then
               V.Item := I;
               Me.Alternar (I);
               E := (others => <>);
               --  avisa o grupo para trazer o foco para ca
               E.Tipo := Comando;
               exit;
            end if;
         end loop;
      elsif E.Tipo = Tecla and then N > 0 then
         if E.Tecla = Cima then
            V.Item := (if V.Item = 1 then N else V.Item - 1);
         elsif E.Tecla = Baixo then
            V.Item := (if V.Item = N then 1 else V.Item + 1);
         elsif E.Tecla = Caractere and then E.Letra = ' ' then
            Me.Alternar (V.Item);
         else
            return;
         end if;
         E.Tipo := Nenhum;
      end if;
   end Tratar;

   overriding function Aceita_Foco (V : Cluster) return Boolean is
      pragma Unreferenced (V);
   begin
      return True;
   end Aceita_Foco;

   overriding function Marcado (V : Check_Boxes; I : Positive) return Boolean is
     ((V.Marcados / 2 ** (I - 1)) mod 2 = 1);

   overriding procedure Alternar (V : in out Check_Boxes; I : Positive) is
   begin
      if V.Marcado (I) then
         V.Marcados := V.Marcados - 2 ** (I - 1);
      else
         V.Marcados := V.Marcados + 2 ** (I - 1);
      end if;
   end Alternar;

   overriding function Marca (V : Check_Boxes; I : Positive) return Wide_Wide_String is
     (if V.Marcado (I) then "[X]" else "[ ]");

   overriding function Marcado (V : Radio_Buttons; I : Positive) return Boolean is
     (V.Marcados = I);

   overriding procedure Alternar (V : in out Radio_Buttons; I : Positive) is
   begin
      V.Marcados := I;
   end Alternar;

   overriding function Marca (V : Radio_Buttons; I : Positive) return Wide_Wide_String is
     (if V.Marcado (I) then "(•)" else "( )");

   function Novas_Caixas (X, Y : Integer; Largura : Positive; Itens : Textos.Vector)
     return Check_Access is
   begin
      return new Check_Boxes'(X => X, Y => Y, L => Largura,
                              A => Natural (Itens.Length),
                              Itens => Itens, Item => 1, Marcados => 0);
   end Novas_Caixas;

   function Novos_Radios (X, Y : Integer; Largura : Positive; Itens : Textos.Vector)
     return Radio_Access is
   begin
      return new Radio_Buttons'(X => X, Y => Y, L => Largura,
                                A => Natural (Itens.Length),
                                Itens => Itens, Item => 1, Marcados => 1);
   end Novos_Radios;

   function Escolhido (V : Radio_Buttons'Class) return Positive is (V.Marcados);

   --  List_Box -------------------------------------------------------------

   overriding procedure Desenhar (V : in out List_Box; P : Pincel) is
      N : constant Natural := Natural (V.Itens.Length);
   begin
      Preencher (P, 0, 0, V.L, V.A, ' ', Preto, Ciano);
      for Lin in 0 .. V.A - 1 loop
         declare
            I : constant Positive := V.Topo + Lin;
         begin
            exit when I > N;
            if I = V.Item then
               Preencher (P, 0, Lin, V.L - 1, 1, ' ', Branco, Verde);
               Escrever (P, 1, Lin, V.Itens (I), (if P.Focado then Branco else Preto),
                         Verde);
            else
               Escrever (P, 1, Lin, V.Itens (I), Preto, Ciano);
            end if;
         end;
      end loop;
      --  barra de rolagem
      Preencher (P, V.L - 1, 0, 1, V.A, '░', Azul, Ciano);
      Escrever (P, V.L - 1, 0, "▲", Azul, Ciano);
      Escrever (P, V.L - 1, V.A - 1, "▼", Azul, Ciano);
      if N > 1 and then V.A > 2 then
         Escrever (P, V.L - 1, 1 + (V.Item - 1) * (V.A - 3) / (N - 1), "■", Azul, Ciano);
      end if;
   end Desenhar;

   procedure Ir_Para (V : in out List_Box; I : Integer) is
      N : constant Natural := Natural (V.Itens.Length);
   begin
      if N = 0 then
         return;
      end if;
      V.Item := Integer'Max (1, Integer'Min (N, I));
      if V.Item < V.Topo then
         V.Topo := V.Item;
      elsif V.Item >= V.Topo + V.A then
         V.Topo := V.Item - V.A + 1;
      end if;
   end Ir_Para;

   overriding procedure Tratar (V : in out List_Box; E : in out Evento) is
   begin
      if E.Tipo = Mouse_Baixo then
         if E.X = V.L - 1 then
            Ir_Para (V, V.Item + (if E.Y < V.A / 2 then -1 else 1));
         elsif V.Topo + E.Y <= Natural (V.Itens.Length) then
            Ir_Para (V, V.Topo + E.Y);
         end if;
      elsif E.Tipo = Tecla and then not E.Alt then
         case E.Tecla is
            when Cima          => Ir_Para (V, V.Item - 1);
            when Baixo         => Ir_Para (V, V.Item + 1);
            when Pagina_Acima  => Ir_Para (V, V.Item - V.A);
            when Pagina_Abaixo => Ir_Para (V, V.Item + V.A);
            when Inicio        => Ir_Para (V, 1);
            when Fim           => Ir_Para (V, Natural (V.Itens.Length));
            when others        => return;
         end case;
      else
         return;
      end if;
      E.Tipo := Nenhum;
   end Tratar;

   overriding function Aceita_Foco (V : List_Box) return Boolean is
      pragma Unreferenced (V);
   begin
      return True;
   end Aceita_Foco;

   function Nova_Lista (X, Y : Integer; Largura, Altura : Positive;
                        Itens : Textos.Vector) return List_Access is
   begin
      return new List_Box'(X => X, Y => Y, L => Largura, A => Altura,
                           Itens => Itens, Item => 1, Topo => 1);
   end Nova_Lista;

end Controls;
