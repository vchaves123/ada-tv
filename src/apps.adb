with Tela; use Tela;

package body Apps is

   procedure Ajustar (App : in out Application'Class) is
   begin
      App.Menu.L := Tela.Largura;
      App.Menu.A := 1;
      App.Area.X := 0;
      App.Area.Y := 1;
      App.Area.L := Tela.Largura;
      App.Area.A := Integer'Max (0, Tela.Altura - 2);
      App.Status.Y := Tela.Altura - 1;
      App.Status.L := Tela.Largura;
      App.Status.A := 1;
   end Ajustar;

   procedure Redesenhar (App : in out Application'Class) is
      Base : constant Pincel := Pincel_Tela;
      P    : Pincel := Base;
   begin
      P.Y0 := 1;
      P.Topo := 1;
      P.Base := Tela.Altura - 1;
      App.Area.Desenhar (P);
      P := Base;
      P.Y0 := App.Status.Y;
      App.Status.Desenhar (P);
      App.Menu.Desenhar (Base);
      Tela.Apresentar;
   end Redesenhar;

   --  Leva o evento ate quem deve trata-lo; na volta pode ser um Comando.
   procedure Despachar (App : in out Application'Class; E : in out Evento) is
      Mouse : constant Boolean := E.Tipo in Mouse_Baixo | Mouse_Arrasta | Mouse_Solta;
   begin
      if E.Tipo = Redimensionou then
         Ajustar (App);
         return;
      end if;

      if App.Modal /= null then
         if Mouse then
            E.Y := E.Y - App.Area.Y;
            --  cliques fora do dialogo sao ignorados
            if E.Tipo = Mouse_Baixo and then not Contem (App.Modal.all, E.X, E.Y) then
               return;
            end if;
            E.X := E.X - App.Modal.X;
            E.Y := E.Y - App.Modal.Y;
         end if;
         App.Modal.Tratar (E);
         App.Modal.Y := Integer'Max (0, Integer'Min (App.Modal.Y, App.Area.A - 1));
         App.Modal.X := Integer'Max (6 - App.Modal.L,
                                     Integer'Min (App.Modal.X, App.Area.L - 6));
         return;
      end if;

      if App.Menu.Aberto > 0 or else (Mouse and then E.Y = 0)
        or else (E.Tipo = Tecla and then (E.Alt or else E.Tecla = F10))
      then
         App.Menu.Tratar (E);
      end if;
      if (E.Tipo = Mouse_Baixo and then E.Y = App.Status.Y)
        or else E.Tipo = Tecla
      then
         App.Status.Tratar (E);
      end if;
      if E.Tipo in Tecla | Mouse_Baixo | Mouse_Arrasta | Mouse_Solta then
         if Mouse then
            E.Y := E.Y - App.Area.Y;
         end if;
         App.Area.Tratar (E);
      end if;
   end Despachar;

   function Proximo_Evento (App : in out Application'Class) return Evento is
   begin
      Redesenhar (App);
      return E : Evento := Tela.Ler_Evento do
         Despachar (App, E);
      end return;
   end Proximo_Evento;

   function Executar_Dialogo (App : in out Application'Class;
                              D   : not null Dialog_Access) return Natural is
      Anterior : constant Dialog_Access := App.Modal;
      E        : Evento;
   begin
      Inserir (App.Area, D);
      App.Area.Atual := View_Access (D);
      App.Modal := D;
      loop
         E := Proximo_Evento (App);
         exit when E.Tipo = Comando
           and then E.Comando in Cm_Ok | Cm_Cancelar | Cm_Fechar;
      end loop;
      App.Modal := Anterior;
      Remover (App.Area, D);
      return E.Comando;
   end Executar_Dialogo;

   procedure Abrir (App : in out Application'Class; J : access View'Class) is
   begin
      Inserir (App.Area, J);
      App.Area.Atual := View_Access (J);
   end Abrir;

   procedure Descartar (D : in out Dialog_Access) is
      V : View_Access := View_Access (D);
   begin
      Destruir (V);
      D := null;
   end Descartar;

   procedure Executar
     (App        : in out Application;
      Ao_Comando : not null access procedure (App : in out Application'Class;
                                              Cmd : Natural))
   is
      E : Evento;
   begin
      Tela.Iniciar;
      Ajustar (App);
      while not App.Terminar loop
         E := Proximo_Evento (App);
         if E.Tipo = Comando then
            case E.Comando is
               when 0 => null;
               when Cm_Sair => App.Terminar := True;
               when Cm_Fechar =>
                  if App.Area.Atual /= null then
                     declare
                        J : View_Access := App.Area.Atual;
                     begin
                        Remover (App.Area, J);
                        Destruir (J);
                     end;
                  end if;
               when others => Ao_Comando (App, E.Comando);
            end case;
         end if;
      end loop;
      App.Area.Liberar_Recursos;
      Tela.Encerrar;
   exception
      when others =>
         Tela.Encerrar;
         raise;
   end Executar;

end Apps;
