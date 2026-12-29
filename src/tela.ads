--  Contrato entre os objetos e o backend.  Coordenadas em celulas, a partir de 0.
package Tela is

   type Cor is (Preto, Vermelho, Verde, Marrom, Azul, Magenta, Ciano, Cinza_Claro,
                Cinza, Vermelho_Claro, Verde_Claro, Amarelo, Azul_Claro,
                Magenta_Claro, Ciano_Claro, Branco);

   type Tipo_Evento is (Nenhum, Tecla, Mouse_Baixo, Mouse_Arrasta, Mouse_Solta,
                        Comando, Redimensionou);

   type Tipo_Tecla is (Caractere, Enter, Esc, Tab, Volta_Tab, Apaga, Delete,
                       Cima, Baixo, Esquerda, Direita, Inicio, Fim,
                       Pagina_Acima, Pagina_Abaixo, F1, F2, F3, F4, F5, F6, F7,
                       F8, F9, F10, Desconhecida);

   type Evento is record
      Tipo    : Tipo_Evento := Nenhum;
      Tecla   : Tipo_Tecla := Desconhecida;
      Letra   : Wide_Wide_Character := ' ';
      Alt     : Boolean := False;
      X, Y    : Integer := 0;
      Comando : Natural := 0;
   end record;

   procedure Iniciar;
   procedure Encerrar;
   function Largura return Positive;
   function Altura return Positive;
   procedure Colocar (X, Y : Integer; C : Wide_Wide_Character; Frente, Fundo : Cor);
   procedure Apresentar;
   function Ler_Evento return Evento;   --  bloqueia ate haver um evento

end Tela;
