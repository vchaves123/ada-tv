with Ada.Strings.Unbounded;                  use Ada.Strings.Unbounded;
with Ada.Strings.UTF_Encoding.Wide_Wide_Strings;
with Ada.Unchecked_Deallocation;
with Interfaces.C;                           use Interfaces.C;
with System;

package body Tela is

   function C_Raw return int with Import, Convention => C, External_Name => "tv_raw";
   procedure C_Restore with Import, Convention => C, External_Name => "tv_restore";
   procedure C_Size (W, H : out int) with Import, Convention => C, External_Name => "tv_size";
   function C_Read (Ms : int) return int with Import, Convention => C, External_Name => "tv_read";
   procedure C_Write (S : System.Address; N : int)
     with Import, Convention => C, External_Name => "tv_write";

   type Celula is record
      C             : Wide_Wide_Character := ' ';
      Frente, Fundo : Cor := Preto;
   end record;

   type Matriz is array (Natural range <>) of Celula;
   type Matriz_Acesso is access Matriz;
   procedure Libera is new Ada.Unchecked_Deallocation (Matriz, Matriz_Acesso);

   Atual, Mostrada : Matriz_Acesso;
   Cols, Lins      : Positive := 1;
   Tudo            : Boolean := True;

   procedure Enviar (S : String) is
      Copia : aliased constant String := S;
   begin
      if Copia'Length > 0 then
         C_Write (Copia'Address, int (Copia'Length));
      end if;
   end Enviar;

   procedure Ajustar_Tamanho is
      W, H : int;
   begin
      C_Size (W, H);
      Cols := Positive (W);
      Lins := Positive (H);
      Libera (Atual);
      Libera (Mostrada);
      Atual    := new Matriz (0 .. Cols * Lins - 1);
      Mostrada := new Matriz (0 .. Cols * Lins - 1);
      Tudo := True;
   end Ajustar_Tamanho;

   procedure Iniciar is
   begin
      if C_Raw /= 0 then
         raise Program_Error with "a entrada e a saida precisam ser um terminal";
      end if;
      --  tela alternativa, sem cursor, mouse com arrasto em formato SGR
      Enviar (ASCII.ESC & "[?1049h" & ASCII.ESC & "[?25l" &
              ASCII.ESC & "[?1002h" & ASCII.ESC & "[?1006h");
      Ajustar_Tamanho;
   end Iniciar;

   procedure Encerrar is
   begin
      C_Restore;
   end Encerrar;

   function Largura return Positive is (Cols);
   function Altura return Positive is (Lins);

   procedure Colocar (X, Y : Integer; C : Wide_Wide_Character; Frente, Fundo : Cor) is
      --  Caracteres de controle nunca vao para o terminal.
      P : constant Natural := Wide_Wide_Character'Pos (C);
      Seguro : constant Wide_Wide_Character :=
        (if P < 32 or else P in 127 .. 159 then '?' else C);
   begin
      if X in 0 .. Cols - 1 and then Y in 0 .. Lins - 1 then
         Atual (Y * Cols + X) := (Seguro, Frente, Fundo);
      end if;
   end Colocar;

   function Numero (N : Natural) return String is
      S : constant String := N'Image;
   begin
      return S (S'First + 1 .. S'Last);
   end Numero;

   function Codigo (C : Cor; Base : Natural) return String is
      P : constant Natural := Cor'Pos (C);
   begin
      return Numero (if P < 8 then Base + P else Base + 60 + P - 8);
   end Codigo;

   procedure Apresentar is
      Saida  : Unbounded_String;
      Cursor : Integer := -1;
   begin
      for I in Atual'Range loop
         if Tudo or else Atual (I) /= Mostrada (I) then
            if Cursor /= I or else I mod Cols = 0 then
               Append (Saida, ASCII.ESC & "[" & Numero (I / Cols + 1) & ";" &
                       Numero (I mod Cols + 1) & "H");
            end if;
            Append (Saida, ASCII.ESC & "[" & Codigo (Atual (I).Frente, 30) & ";" &
                    Codigo (Atual (I).Fundo, 40) & "m");
            Append (Saida, Ada.Strings.UTF_Encoding.Wide_Wide_Strings.Encode
                      ((1 => Atual (I).C)));
            Mostrada (I) := Atual (I);
            Cursor := I + 1;
         end if;
      end loop;
      Tudo := False;
      Enviar (To_String (Saida));
   end Apresentar;

   --  Entrada -------------------------------------------------------------

   function Byte_Seguinte return Integer is (Integer (C_Read (30)));

   function Simples (T : Tipo_Tecla) return Evento is
     ((Tipo => Tecla, Tecla => T, others => <>));

   function Letra_UTF8 (Primeiro : Natural) return Evento is
      Extra : Natural;
      V     : Natural;
      B     : Integer;
   begin
      case Primeiro is
         when 0 .. 127   => Extra := 0; V := Primeiro;
         when 192 .. 223 => Extra := 1; V := Primeiro mod 32;
         when 224 .. 239 => Extra := 2; V := Primeiro mod 16;
         when 240 .. 247 => Extra := 3; V := Primeiro mod 8;
         when others     => return (others => <>);
      end case;
      for I in 1 .. Extra loop
         B := Byte_Seguinte;
         if B not in 128 .. 191 then
            return (others => <>);
         end if;
         V := V * 64 + B mod 64;
      end loop;
      if V < 32 or else V > 16#10FFFF# then
         return (others => <>);
      end if;
      return (Tipo => Tecla, Tecla => Caractere,
              Letra => Wide_Wide_Character'Val (V), others => <>);
   end Letra_UTF8;

   --  Sequencias ESC [ ... : teclas especiais e mouse (ESC [ < b;x;y M|m)
   function Sequencia_CSI return Evento is
      Params : array (1 .. 3) of Natural := (others => 0);
      N      : Positive := 1;
      Mouse  : Boolean := False;
      B      : Integer;
   begin
      loop
         B := Byte_Seguinte;
         if B < 0 then
            return (others => <>);
         elsif B = Character'Pos ('<') then
            Mouse := True;
         elsif B in 48 .. 57 then
            Params (N) := Natural'Min (Params (N) * 10 + B - 48, 100_000);
         elsif B = Character'Pos (';') then
            N := Positive'Min (N + 1, 3);
         else
            exit;
         end if;
      end loop;

      if Mouse then
         --  So o botao esquerdo (0); 32 indica movimento com o botao preso.
         if Params (1) mod 4 /= 0 or else Params (1) >= 64 then
            return (others => <>);
         end if;
         return (Tipo => (if B = Character'Pos ('m') then Mouse_Solta
                          elsif (Params (1) / 32) mod 2 = 1 then Mouse_Arrasta
                          else Mouse_Baixo),
                 X => Params (2) - 1, Y => Params (3) - 1, others => <>);
      end if;

      case Character'Val (B) is
         when 'A' => return Simples (Cima);
         when 'B' => return Simples (Baixo);
         when 'C' => return Simples (Direita);
         when 'D' => return Simples (Esquerda);
         when 'H' => return Simples (Inicio);
         when 'F' => return Simples (Fim);
         when 'Z' => return Simples (Volta_Tab);
         when '~' =>
            case Params (1) is
               when 1 | 7 => return Simples (Inicio);
               when 3     => return Simples (Delete);
               when 4 | 8 => return Simples (Fim);
               when 5     => return Simples (Pagina_Acima);
               when 6     => return Simples (Pagina_Abaixo);
               when 15    => return Simples (F5);
               when 17    => return Simples (F6);
               when 18    => return Simples (F7);
               when 19    => return Simples (F8);
               when 20    => return Simples (F9);
               when 21    => return Simples (F10);
               when others => return (others => <>);
            end case;
         when others => return (others => <>);
      end case;
   end Sequencia_CSI;

   function Decodificar (B : Natural) return Evento is
      C : Integer;
      E : Evento;
   begin
      case B is
         when 13 | 10 => return Simples (Enter);
         when 9       => return Simples (Tab);
         when 8 | 127 => return Simples (Apaga);
         when 27      => null;
         when others  => return Letra_UTF8 (B);
      end case;

      C := Byte_Seguinte;
      if C < 0 then
         return Simples (Esc);
      elsif C = Character'Pos ('[') then
         return Sequencia_CSI;
      elsif C = Character'Pos ('O') then
         case Byte_Seguinte is
            when 80 => return Simples (F1);
            when 81 => return Simples (F2);
            when 82 => return Simples (F3);
            when 83 => return Simples (F4);
            when others => return (others => <>);
         end case;
      else
         E := Letra_UTF8 (C);
         E.Alt := True;
         return E;
      end if;
   end Decodificar;

   function Ler_Evento return Evento is
      B    : int;
      W, H : int;
   begin
      loop
         B := C_Read (200);
         if B >= 0 then
            declare
               E : constant Evento := Decodificar (Natural (B));
            begin
               if E.Tipo /= Nenhum then
                  return E;
               end if;
            end;
         elsif B = -2 then
            raise Program_Error with "terminal fechado";
         else
            C_Size (W, H);
            if Positive (W) /= Cols or else Positive (H) /= Lins then
               Ajustar_Tamanho;
               return (Tipo => Redimensionou, others => <>);
            end if;
         end if;
      end loop;
   end Ler_Evento;

end Tela;
