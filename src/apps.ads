--  TApplication: tela, laco de eventos e dialogos modais.
with Menus;
with Views;   use Views;
with Windows; use Windows;

package Apps is

   type Application is tagged limited record
      Area     : aliased Windows.Desktop;
      Menu     : Menus.Menu_Bar;
      Status   : Menus.Status_Line;
      Modal    : Dialog_Access;
      Terminar : Boolean := False;
   end record;

   --  Roda ate o comando Cm_Sair.  Cm_Sair e Cm_Fechar sao tratados aqui;
   --  os demais sao entregues a Ao_Comando.
   procedure Executar
     (App        : in out Application;
      Ao_Comando : not null access procedure (App : in out Application'Class;
                                              Cmd : Natural));

   --  Abre o dialogo de forma modal e devolve o comando que o fechou.
   --  O dialogo continua existindo, para se ler os campos; depois, Descartar.
   function Executar_Dialogo (App : in out Application'Class;
                              D   : not null Dialog_Access) return Natural;
   procedure Abrir (App : in out Application'Class; J : access View'Class);
   procedure Descartar (D : in out Dialog_Access);

end Apps;
