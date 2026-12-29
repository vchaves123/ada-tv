with Apps;     use Apps;
with Controls; use Controls;
with Tela;     use Tela;
with Views;    use Views;
with Windows;  use Windows;

procedure Demo is
   Cm_Cadastro : constant := Cm_Usuario;
   Cm_Sobre    : constant := Cm_Usuario + 1;

   App : Application;

   procedure Sobre (App : in out Application'Class) is
      D     : Dialog_Access := Novo_Dialogo (18, 5, 44, 9, "Sobre");
   begin
      Inserir (D.all, Novo_Texto (3, 2, "Biblioteca de objetos em modo texto."));
      Inserir (D.all, Novo_Texto (3, 3, "Escrita em Ada."));
      Inserir (D.all, Novo_Botao (17, 5, "~O~K", Cm_Ok, Padrao => True));
      declare
         Fechou_Com : constant Natural := Executar_Dialogo (App, D);
         pragma Unreferenced (Fechou_Com);
      begin
         null;
      end;
      Descartar (D);
   end Sobre;

   procedure Cadastro (App : in out Application'Class) is
      D : Dialog_Access := Novo_Dialogo (10, 1, 58, 19, "Cadastro de máquina");
      Nome   : constant Input_Access := Nova_Entrada (20, 2, 30, Maximo => 63);
      Senha  : constant Input_Access := Nova_Entrada (20, 4, 30, Senha => True);
      Servicos, Sistemas, Redes : Textos.Vector;
   begin
      Servicos.Append ("~S~SH");
      Servicos.Append ("~N~TP");
      Redes.Append ("~D~HCP");
      Redes.Append ("~E~stática");
      Sistemas.Append ("NetBSD");
      Sistemas.Append ("FreeBSD");
      Sistemas.Append ("OpenBSD");
      Sistemas.Append ("Linux");
      Sistemas.Append ("illumos");
      Sistemas.Append ("Outro");

      declare
         Caixas : constant Check_Access := Novas_Caixas (3, 7, 20, Servicos);
         Radios : constant Radio_Access := Novos_Radios (3, 11, 20, Redes);
         Lista  : constant List_Access  := Nova_Lista (28, 7, 26, 4, Sistemas);
      begin
         Inserir (D.all, Novo_Texto (3, 2, "Nome:"));
         Inserir (D.all, Nome);
         Inserir (D.all, Novo_Texto (3, 4, "Senha:"));
         Inserir (D.all, Senha);
         Inserir (D.all, Novo_Texto (3, 6, "Serviços"));
         Inserir (D.all, Caixas);
         Inserir (D.all, Novo_Texto (3, 10, "Rede"));
         Inserir (D.all, Radios);
         Inserir (D.all, Novo_Texto (28, 6, "Sistema"));
         Inserir (D.all, Lista);
         Inserir (D.all, Novo_Botao (15, 15, "~O~K", Cm_Ok, Padrao => True));
         Inserir (D.all, Novo_Botao (31, 15, "~C~ancelar", Cm_Cancelar));

         if Executar_Dialogo (App, D) = Cm_Ok then
            declare
               J : constant Window_Access := Nova_Janela (4, 3, 40, 8, "Resultado");
            begin
               Inserir (J.all, Novo_Texto (2, 2, "Nome: " & Valor (Nome.all)));
               Inserir (J.all, Novo_Texto
                          (2, 3, "Sistema: " & Sistemas (Lista.Item)));
               Inserir (J.all, Novo_Texto
                          (2, 4, "SSH: " & (if Caixas.Marcado (1) then "sim" else "não")));
               Inserir (J.all, Novo_Texto
                          (2, 5, "Rede: " &
                             (if Escolhido (Radios.all) = 1 then "DHCP" else "estática")));
               Abrir (App, J);
            end;
         end if;
      end;
      Descartar (D);
   end Cadastro;

   procedure Ao_Comando (App : in out Application'Class; Cmd : Natural) is
   begin
      case Cmd is
         when Cm_Cadastro => Cadastro (App);
         when Cm_Sobre    => Sobre (App);
         when others      => null;
      end case;
   end Ao_Comando;

begin
   App.Menu.Novo_Menu ("~A~rquivo");
   App.Menu.Novo_Item ("~N~ovo cadastro   F2", Cm_Cadastro);
   App.Menu.Novo_Item ("~S~air          Alt-X", Cm_Sair);
   App.Menu.Novo_Menu ("A~j~uda");
   App.Menu.Novo_Item ("~S~obre", Cm_Sobre);

   App.Status.Novo_Atalho ("~F2~ Cadastro", Cm_Cadastro, Tecla => F2);
   App.Status.Novo_Atalho ("~F10~ Menu", 0);
   App.Status.Novo_Atalho ("~Alt-X~ Sair", Cm_Sair, Alt => True, Letra => 'x');

   App.Executar (Ao_Comando'Access);
end Demo;
