package body Splash_Box is

   overriding procedure Draw (D : in out TSplash; P : TPainter) is
   begin
      --  coordinates are relative to the view; the painter clips
      FillRect (P, 0, 0, D.Width, D.Height, ' ', Black, LightGray);
      WriteStr (P, 16, 2, "Welcome", White, LightGray);
      WriteStr (P, 13, 4, "Press any key", Blue, LightGray);
   end Draw;

   overriding procedure HandleEvent (D : in out TSplash; E : in out TEvent) is
   begin
      if E.What in evKeyDown | evMouseDown then
         E := (What => evCommand, Command => cmOK, others => <>);
      end if;
   end HandleEvent;

   overriding function ClosesOutside (D : TSplash) return Boolean is (True);

   function NewSplash (X, Y : Integer) return PDialog is
      D : constant PDialog := new TSplash;
   begin
      D.SetBounds (X, Y, Box_Width, Box_Height);
      D.SetFlags ((others => False));   --  no close box, does not move
      return D;
   end NewSplash;

end Splash_Box;
