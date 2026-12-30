--  Generates an HTML API reference from the package specifications.
--
--  Usage: docgen SOURCE_DIR OUTPUT_DIR
--
--  It is not a general Ada parser: it reads the style of this project.  The
--  comment of a declaration is the block right above it, with no blank line in
--  between, and record components carry their comment on the same line.
--  The sources are handled as bytes, so UTF-8 passes through unchanged.
with Ada.Characters.Handling;   use Ada.Characters.Handling;
with Ada.Command_Line;          use Ada.Command_Line;
with Ada.Containers.Vectors;
with Ada.Directories;
with Ada.Strings;               use Ada.Strings;
with Ada.Strings.Fixed;         use Ada.Strings.Fixed;
with Ada.Strings.Maps;          use Ada.Strings.Maps;
with Ada.Strings.Unbounded;     use Ada.Strings.Unbounded;
with Ada.Text_IO;               use Ada.Text_IO;

procedure Docgen is

   LF : constant Character := ASCII.LF;

   function "+" (S : String) return Unbounded_String
     renames To_Unbounded_String;
   function "-" (S : Unbounded_String) return String renames To_String;

   package Text_Vectors is new Ada.Containers.Vectors
     (Positive, Unbounded_String);
   package Text_Sorting is new Text_Vectors.Generic_Sorting;

   type TKind is (K_Constant, K_Type, K_Instance, K_Subprogram);

   type TDecl is record
      Kind        : TKind;
      Unit        : Positive;
      Name        : Unbounded_String;
      Code        : Unbounded_String;   --  declaration as written
      Doc         : Unbounded_String;   --  comment, one line per LF
      Parent      : Unbounded_String;   --  type: the type it extends
      Target      : Unbounded_String;   --  access type: designated type
      Is_Record   : Boolean := False;
      Owner       : Unbounded_String;   --  subprogram: type it belongs to
      Constructor : Boolean := False;
      Anchor      : Unbounded_String;
   end record;
   package Decl_Vectors is new Ada.Containers.Vectors (Positive, TDecl);

   type TUnit is record
      Name : Unbounded_String;
      File : Unbounded_String;
      Doc  : Unbounded_String;
   end record;
   package Unit_Vectors is new Ada.Containers.Vectors (Positive, TUnit);

   Units : Unit_Vectors.Vector;
   Decls : Decl_Vectors.Vector;

   --  Text helpers ---------------------------------------------------------

   function Is_Word (C : Character) return Boolean is
     (Is_Alphanumeric (C) or else C = '_');

   Blank : constant Character_Set := To_Set (" " & ASCII.HT & ASCII.CR);

   function Clean (S : String) return String is
     (Trim (S, Blank, Blank));

   function Starts (S, Prefix : String) return Boolean is
     (S'Length >= Prefix'Length
      and then S (S'First .. S'First + Prefix'Length - 1) = Prefix);

   --  Line without its comment.
   function Code_Part (S : String) return String is
      I : constant Natural := Index (S, "--");
   begin
      return (if I = 0 then S else S (S'First .. I - 1));
   end Code_Part;

   --  Comment of the line, without the dashes.
   function Comment_Part (S : String) return String is
      I : constant Natural := Index (S, "--");
   begin
      return (if I = 0 then "" else Clean (S (I + 2 .. S'Last)));
   end Comment_Part;

   --  First identifier of S at or after From.
   function Word_At (S : String; From : Positive) return String is
      I : Positive := From;
      J : Natural;
   begin
      while I <= S'Last and then not Is_Word (S (I)) loop
         I := I + 1;
      end loop;
      J := I;
      while J <= S'Last and then (Is_Word (S (J)) or else S (J) = '.') loop
         J := J + 1;
      end loop;
      return S (I .. J - 1);
   end Word_At;

   --  Type named after a ':', 'return' or 'access', skipping the modes.
   function Type_At (S : String; From : Positive) return String is
      I : Positive := From;
   begin
      loop
         declare
            W : constant String := Word_At (S, I);
         begin
            if W not in "in" | "out" | "not" | "null" | "access" | "all"
              | "constant" | "aliased"
            then
               return W;
            end if;
            I := Index (S, W, I) + W'Length;
         end;
      end loop;
   end Type_At;

   function Escape (S : String) return String is
      R : Unbounded_String;
   begin
      for C of S loop
         case C is
            when '<'    => Append (R, "&lt;");
            when '>'    => Append (R, "&gt;");
            when '&'    => Append (R, "&amp;");
            when '"'    => Append (R, "&quot;");
            when others => Append (R, C);
         end case;
      end loop;
      return -R;
   end Escape;

   --  Comment block as HTML paragraphs.
   function Paragraphs (Doc : Unbounded_String) return String is
      S     : constant String := -Doc;
      R     : Unbounded_String;
      Open  : Boolean := False;
      First : Positive := S'First;
   begin
      for I in S'Range loop
         if S (I) = LF then
            if I = First then
               if Open then
                  Append (R, "</p>");
                  Open := False;
               end if;
            else
               Append (R, (if Open then " " else "<p>"));
               Append (R, Escape (S (First .. I - 1)));
               Open := True;
            end if;
            First := I + 1;
         end if;
      end loop;
      if Open then
         Append (R, "</p>");
      end if;
      return -R;
   end Paragraphs;

   --  First sentence of a comment, for the summaries.
   function Summary (Doc : Unbounded_String) return String is
      S : String := -Doc;
   begin
      for C of S loop
         if C = LF then
            C := ' ';
         end if;
      end loop;
      for I in S'Range loop
         if S (I) = '.' and then (I = S'Last or else S (I + 1) = ' ') then
            return Escape (S (S'First .. I));
         end if;
      end loop;
      return Escape (Clean (S));
   end Summary;

   --  Parsing --------------------------------------------------------------

   procedure Classify (D : in out TDecl; Flat : String) is
      S : constant String :=
        (if Starts (Flat, "overriding ")
         then Clean (Flat (Flat'First + 11 .. Flat'Last)) else Flat);
   begin
      if Starts (S, "type ") then
         D.Kind := K_Type;
         D.Name := +Word_At (S, S'First + 5);
         D.Is_Record := Index (S, " record") > 0
           or else Index (S, " private;") > 0;
         if Index (S, " new ") > 0 then
            D.Parent := +Word_At (S, Index (S, " new ") + 5);
         elsif Index (S, " is access ") > 0 then
            D.Target := +Type_At (S, Index (S, " is access ") + 4);
         end if;
      elsif Starts (S, "package ") then
         D.Kind := K_Instance;
         D.Name := +Word_At (S, S'First + 8);
      elsif Starts (S, "procedure ") then
         D.Kind := K_Subprogram;
         D.Name := +Word_At (S, S'First + 10);
      elsif Starts (S, "function ") then
         D.Kind := K_Subprogram;
         D.Name := +Word_At (S, S'First + 9);
      else
         D.Kind := K_Constant;
         D.Name := +Word_At (S, S'First);
      end if;
   end Classify;

   procedure Parse (Path : String) is
      File      : File_Type;
      Unit      : TUnit;
      Unit_No   : constant Positive := Natural (Units.Length) + 1;
      In_Spec   : Boolean := False;
      Pending   : Unbounded_String;    --  comment waiting for a declaration
      Code      : Unbounded_String;
      Flat      : Unbounded_String;    --  the same without comments
      Depth     : Integer := 0;
      In_Record : Boolean := False;
   begin
      Unit.File := +Ada.Directories.Simple_Name (Path);
      Open (File, In_File, Path);
      while not End_Of_File (File) loop
         declare
            Raw  : constant String := Get_Line (File);
            Line : constant String :=
              (if Raw'Length > 0 and then Raw (Raw'Last) = ASCII.CR
               then Raw (Raw'First .. Raw'Last - 1) else Raw);
            Text : constant String := Clean (Line);
            Part : constant String := Clean (Code_Part (Line));
         begin
            if Length (Code) = 0 and then Starts (Text, "--") then
               Append (Pending, Comment_Part (Text) & LF);
            elsif Length (Code) = 0 and then Text = "" then
               if In_Spec then
                  Pending := Null_Unbounded_String;
               end if;
            elsif not In_Spec then
               if Starts (Part, "package ") then
                  Unit.Name := +Word_At (Part, Part'First + 8);
                  Unit.Doc := Pending;
                  Pending := Null_Unbounded_String;
                  In_Spec := True;
               end if;
            elsif Length (Code) = 0
              and then (Starts (Part, "end ") or else Part = "private")
            then
               exit;    --  the private part is not part of the API
            elsif Length (Code) = 0 and then Starts (Part, "pragma ") then
               Pending := Null_Unbounded_String;   --  not a declaration
            else
               Append (Code,
                       (if Starts (Line, "   ")
                        then Line (Line'First + 3 .. Line'Last) else Line) & LF);
               Append (Flat, Part & " ");
               for C of Part loop
                  if C = '(' then
                     Depth := Depth + 1;
                  elsif C = ')' then
                     Depth := Depth - 1;
                  end if;
               end loop;
               if Index (Part, "record") > 0
                 and then Index (Part, "null record") = 0
                 and then Index (Part, "end record") = 0
               then
                  In_Record := True;
               end if;
               if (In_Record and then Index (Part, "end record;") > 0)
                 or else (not In_Record and then Depth = 0
                          and then Part'Length > 0
                          and then Part (Part'Last) = ';')
               then
                  declare
                     D : TDecl;
                     S : constant String := Clean (-Flat);
                  begin
                     D.Unit := Unit_No;
                     D.Code := Code;
                     D.Doc := Pending;
                     Classify (D, S);
                     --  "type X;" only announces the full declaration
                     if not (D.Kind = K_Type
                             and then Index (S, " is ") = 0)
                     then
                        Decls.Append (D);
                        Pending := Null_Unbounded_String;
                     end if;
                  end;
                  Code := Null_Unbounded_String;
                  Flat := Null_Unbounded_String;
                  In_Record := False;
               end if;
            end if;
         end;
      end loop;
      Close (File);
      Units.Append (Unit);
   end Parse;

   --  Lookup ---------------------------------------------------------------

   --  Position of the type with this name, or 0.
   function Find_Type (Name : String) return Natural is
   begin
      for I in 1 .. Natural (Decls.Length) loop
         if Decls (I).Kind = K_Type and then -Decls (I).Name = Name then
            return I;
         end if;
      end loop;
      return 0;
   end Find_Type;

   --  Record type that a parameter of type Name works on, or "".
   function Class_Of (Name : String; Unit : Positive) return String is
      Base : constant String :=
        (if Index (Name, ".") > 0 then Name (Index (Name, ".") + 1 .. Name'Last)
         else Name);
      I : constant Natural := Find_Type (Base);
   begin
      if I = 0 or else Decls (I).Unit /= Unit then
         return "";
      elsif Length (Decls (I).Target) > 0 then
         return Class_Of (-Decls (I).Target, Unit);
      elsif Decls (I).Is_Record or else Length (Decls (I).Parent) > 0 then
         return Base;
      else
         return "";
      end if;
   end Class_Of;

   --  Decides which type each subprogram belongs to and names the anchors.
   procedure Resolve is
   begin
      for I in 1 .. Natural (Decls.Length) loop
         declare
            D     : TDecl := Decls (I);
            Flat  : String := -D.Code;
            Same  : Natural := 0;
            Paren : Natural;
            Ret   : Natural;
         begin
            for C of Flat loop
               if C = LF then
                  C := ' ';
               end if;
            end loop;
            Paren := Index (Flat, "(");
            Ret := Index (Flat, " return ", Backward);
            if D.Kind = K_Subprogram then
               if Starts (-D.Name, "New") and then Ret > 0 then
                  D.Owner := +Class_Of (Type_At (Flat, Ret + 8), D.Unit);
                  D.Constructor := Length (D.Owner) > 0;
               end if;
               if not D.Constructor and then Paren > 0 then
                  D.Owner := +Class_Of
                    (Type_At (Flat, Index (Flat, ":", Paren) + 1), D.Unit);
               end if;
            end if;
            for J in 1 .. I - 1 loop
               if Decls (J).Unit = D.Unit and then Decls (J).Name = D.Name then
                  Same := Same + 1;
               end if;
            end loop;
            D.Anchor := D.Name;
            if Same > 0 then
               Append (D.Anchor, "-" & Trim (Natural'Image (Same + 1), Both));
            end if;
            Decls.Replace_Element (I, D);
         end;
      end loop;
   end Resolve;

   --  HTML -----------------------------------------------------------------

   function Page (Unit : Positive) return String is
     (To_Lower (-Units (Unit).Name) & ".html");

   function Link (I : Positive) return String is
     ("<a href=""" & Page (Decls (I).Unit) & "#" & (-Decls (I).Anchor) & """>"
      & (-Decls (I).Name) & "</a>");

   function Type_Link (Name : String) return String is
      I : constant Natural := Find_Type (Name);
   begin
      return (if I = 0 then Escape (Name) else Link (I));
   end Type_Link;

   --  Code with links to the types of the library; comments are left alone.
   function Highlight (Code : String) return String is
      R       : Unbounded_String;
      I       : Positive := Code'First;
      Comment : Boolean := False;
   begin
      while I <= Code'Last loop
         if not Comment and then Starts (Code (I .. Code'Last), "--") then
            Append (R, "<span class=""c"">");
            Comment := True;
         end if;
         if Code (I) = LF and then Comment then
            Append (R, "</span>");
            Comment := False;
         end if;
         if Is_Word (Code (I)) and then not Comment then
            declare
               J : Positive := I;
            begin
               while J < Code'Last and then Is_Word (Code (J + 1)) loop
                  J := J + 1;
               end loop;
               Append (R, Type_Link (Code (I .. J)));
               I := J + 1;
            end;
         else
            Append (R, Escape (Code (I .. I)));
            I := I + 1;
         end if;
      end loop;
      if Comment then
         Append (R, "</span>");
      end if;
      return -R;
   end Highlight;

   function Code_Block (D : TDecl) return String is
      S : constant String := -D.Code;
   begin
      return "<pre>" & Highlight (S (S'First .. S'Last - 1)) & "</pre>";
   end Code_Block;

   procedure Header (F : File_Type; Title : String) is
   begin
      Put_Line (F, "<!DOCTYPE html>");
      Put_Line (F, "<html lang=""en""><head><meta charset=""utf-8"">");
      Put_Line (F, "<meta name=""viewport"" "
                & "content=""width=device-width, initial-scale=1"">");
      Put_Line (F, "<title>" & Title & " - ada-tv</title>");
      Put_Line (F, "<link rel=""stylesheet"" href=""style.css""></head><body>");
      Put (F, "<nav><a href=""index.html""><b>ada-tv</b></a>");
      for U in 1 .. Positive (Units.Length) loop
         Put (F, "<a href=""" & Page (U) & """>" & (-Units (U).Name) & "</a>");
      end loop;
      Put_Line (F, "</nav><main>");
   end Header;

   procedure Footer (F : File_Type) is
   begin
      Put_Line (F, "</main></body></html>");
   end Footer;

   procedure Detail (F : File_Type; D : TDecl) is
   begin
      Put_Line (F, "<section class=""item"" id=""" & (-D.Anchor) & """>");
      Put_Line (F, "<h4>" & (-D.Name) & "</h4>");
      Put_Line (F, Code_Block (D));
      Put_Line (F, Paragraphs (D.Doc));
      --  the method of an ancestor that this one replaces
      if Starts (-D.Code, "overriding ") then
         declare
            Parent : Natural := Find_Type (-D.Owner);
         begin
            while Parent > 0 loop
               Parent := Find_Type (-Decls (Parent).Parent);
               exit when Parent = 0;
               for J in 1 .. Positive (Decls.Length) loop
                  if Decls (J).Kind = K_Subprogram
                    and then Decls (J).Name = D.Name
                    and then Decls (J).Owner = Decls (Parent).Name
                  then
                     Put_Line (F, "<p class=""meta"">Overrides " & Link (J)
                               & " of " & Type_Link (-Decls (Parent).Name)
                               & ".</p>");
                     Parent := 0;
                     exit;
                  end if;
               end loop;
            end loop;
         end;
      end if;
      Put_Line (F, "</section>");
   end Detail;

   --  Table of the components of a record type.
   procedure Components (F : File_Type; D : TDecl) is
      S      : constant String := -D.Code;
      First  : Positive := S'First;
      Inside : Boolean := False;
      Opened : Boolean := False;
   begin
      for I in S'Range loop
         if S (I) = LF then
            declare
               Line  : constant String := S (First .. I - 1);
               Part  : constant String := Clean (Code_Part (Line));
               Colon : constant Natural := Index (Part, " : ");
            begin
               if Index (Part, "end record") > 0 then
                  Inside := False;
               elsif Inside and then Colon > 0 then
                  if not Opened then
                     Put_Line (F, "<h4>Components</h4><table><tr><th>Name</th>"
                               & "<th>Type and default</th>"
                               & "<th>Description</th></tr>");
                     Opened := True;
                  end if;
                  Put_Line
                    (F, "<tr><td><code>"
                     & Escape (Clean (Part (Part'First .. Colon)))
                     & "</code></td><td><code>"
                     & Highlight (Clean (Part (Colon + 3 .. Part'Last - 1)))
                     & "</code></td><td>" & Escape (Comment_Part (Line))
                     & "</td></tr>");
               elsif Index (Part, "record") > 0
                 and then Index (Part, "null record") = 0
               then
                  Inside := True;
               end if;
            end;
            First := I + 1;
         end if;
      end loop;
      if Opened then
         Put_Line (F, "</table>");
      end if;
   end Components;

   procedure Class_Section (F : File_Type; T : TDecl) is
      Name : constant String := -T.Name;

      procedure Group (Title : String; Constructors : Boolean) is
         Opened : Boolean := False;
      begin
         for D of Decls loop
            if D.Kind = K_Subprogram and then D.Unit = T.Unit
              and then -D.Owner = Name and then D.Constructor = Constructors
            then
               if not Opened then
                  Put_Line (F, "<h3>" & Title & "</h3>");
                  Opened := True;
               end if;
               Detail (F, D);
            end if;
         end loop;
      end Group;

      --  Ancestors, subclasses and inherited subprograms
      procedure Relations is
         Chain : Unbounded_String;
         Subs  : Unbounded_String;
         P     : Natural := Find_Type (-T.Parent);
      begin
         while P > 0 loop
            Chain := +(Link (P) & " &rsaquo; " & (-Chain));
            P := Find_Type (-Decls (P).Parent);
         end loop;
         if Length (Chain) > 0 then
            Put_Line (F, "<p class=""meta"">Inheritance: " & (-Chain)
                      & "<b>" & Name & "</b></p>");
         end if;
         for J in 1 .. Positive (Decls.Length) loop
            if Decls (J).Kind = K_Type and then -Decls (J).Parent = Name then
               Append (Subs, (if Length (Subs) > 0 then ", " else "")
                       & Link (J));
            end if;
         end loop;
         if Length (Subs) > 0 then
            Put_Line (F, "<p class=""meta"">Direct subclasses: " & (-Subs)
                      & "</p>");
         end if;
      end Relations;

      procedure Inherited is
         Seen : Unbounded_String := +" ";
         P    : Natural := Find_Type (-T.Parent);
      begin
         for D of Decls loop
            if D.Kind = K_Subprogram and then -D.Owner = Name then
               Append (Seen, (-D.Name) & " ");
            end if;
         end loop;
         while P > 0 loop
            declare
               List : Unbounded_String;
            begin
               for J in 1 .. Positive (Decls.Length) loop
                  declare
                     D : constant TDecl := Decls (J);
                  begin
                     if D.Kind = K_Subprogram and then not D.Constructor
                       and then D.Owner = Decls (P).Name
                       and then Index (Seen, " " & (-D.Name) & " ") = 0
                     then
                        Append (List, (if Length (List) > 0 then ", " else "")
                                & Link (J));
                        Append (Seen, (-D.Name) & " ");
                     end if;
                  end;
               end loop;
               if Length (List) > 0 then
                  Put_Line (F, "<p class=""meta"">Inherited from " & Link (P)
                            & ": " & (-List) & "</p>");
               end if;
            end;
            P := Find_Type (-Decls (P).Parent);
         end loop;
      end Inherited;
   begin
      Put_Line (F, "<article id=""" & (-T.Anchor) & """>");
      Put_Line (F, "<h2>" & Name & "</h2>");
      Relations;
      Put_Line (F, Paragraphs (T.Doc));
      Put_Line (F, Code_Block (T));
      Components (F, T);
      Group ("Constructors", True);
      Group ("Subprograms", False);
      Inherited;
      Put_Line (F, "</article>");
   end Class_Section;

   function Is_Class (D : TDecl) return Boolean is
     (D.Kind = K_Type
      and then (D.Is_Record or else Length (D.Parent) > 0));

   procedure Unit_Page (Dir : String; U : Positive) is
      F : File_Type;

      --  Declarations of one group, after its title if there is any.
      procedure Plain (Title : String;
                       Want  : not null access function (D : TDecl)
                                 return Boolean) is
         Opened : Boolean := False;
      begin
         for D of Decls loop
            if D.Unit = U and then Want (D) then
               if not Opened then
                  Put_Line (F, "<h2>" & Title & "</h2>");
                  Opened := True;
               end if;
               Detail (F, D);
            end if;
         end loop;
      end Plain;

      function Constants (D : TDecl) return Boolean is (D.Kind = K_Constant);
      function Other_Types (D : TDecl) return Boolean is
        ((D.Kind = K_Type and then not Is_Class (D))
         or else D.Kind = K_Instance);
      function Free_Subprograms (D : TDecl) return Boolean is
        (D.Kind = K_Subprogram and then Length (D.Owner) = 0);
   begin
      Create (F, Out_File, Dir & "/" & Page (U));
      Header (F, -Units (U).Name);
      Put_Line (F, "<h1>Package " & (-Units (U).Name) & "</h1>");
      Put_Line (F, Paragraphs (Units (U).Doc));
      Put_Line (F, "<p class=""meta"">Source: <code>src/"
                & (-Units (U).File) & "</code></p>");

      Put_Line (F, "<h2>Summary</h2><table><tr><th>Name</th>"
                & "<th>Description</th></tr>");
      for I in 1 .. Positive (Decls.Length) loop
         declare
            D : constant TDecl := Decls (I);
         begin
            if D.Unit = U and then not Starts (-D.Code, "overriding ") then
               Put_Line (F, "<tr><td><code>" & Link (I) & "</code></td><td>"
                         & Summary (D.Doc) & "</td></tr>");
            end if;
         end;
      end loop;
      Put_Line (F, "</table>");

      Plain ("Constants", Constants'Access);
      Plain ("Simple types and instances", Other_Types'Access);
      for D of Decls loop
         if D.Unit = U and then Is_Class (D) then
            Class_Section (F, D);
         end if;
      end loop;
      Plain ("Other subprograms", Free_Subprograms'Access);
      Footer (F);
      Close (F);
   end Unit_Page;

   procedure Tree (F : File_Type; Parent : String) is
      Opened : Boolean := False;
   begin
      for I in 1 .. Positive (Decls.Length) loop
         if Is_Class (Decls (I)) and then Length (Decls (I).Parent) > 0
           and then -Decls (I).Parent = Parent
         then
            if not Opened then
               Put_Line (F, "<ul>");
               Opened := True;
            end if;
            Put (F, "<li>" & Link (I));
            Tree (F, -Decls (I).Name);
            Put_Line (F, "</li>");
         end if;
      end loop;
      if Opened then
         Put_Line (F, "</ul>");
      end if;
   end Tree;

   procedure Index_Page (Dir : String) is
      F     : File_Type;
      Names : Text_Vectors.Vector;
   begin
      Create (F, Out_File, Dir & "/index.html");
      Header (F, "API reference");
      Put_Line (F, "<h1>ada-tv API reference</h1>");
      Put_Line (F, "<p>A text mode UI library in Ada on the Turbo Vision "
                & "model.</p>");
      Put_Line (F, "<h2>Packages</h2><table><tr><th>Package</th>"
                & "<th>Contents</th></tr>");
      for U in 1 .. Positive (Units.Length) loop
         Put_Line (F, "<tr><td><a href=""" & Page (U) & """>"
                   & (-Units (U).Name) & "</a></td><td>"
                   & Summary (Units (U).Doc) & "</td></tr>");
      end loop;
      Put_Line (F, "</table><h2>Class hierarchy</h2><ul>");
      for I in 1 .. Positive (Decls.Length) loop
         --  roots: tagged records that extend nothing
         if Decls (I).Kind = K_Type and then Length (Decls (I).Parent) = 0
           and then Index (Decls (I).Code, "tagged") > 0
         then
            Put (F, "<li>" & Link (I));
            Tree (F, -Decls (I).Name);
            Put_Line (F, "</li>");
         end if;
      end loop;
      Put_Line (F, "</ul><h2>Index</h2><table><tr><th>Name</th>"
                & "<th>Where</th><th>Description</th></tr>");
      --  "key|position", sorted without case
      for I in 1 .. Positive (Decls.Length) loop
         if not Starts (-Decls (I).Code, "overriding ") then
            Names.Append (+(To_Lower (-Decls (I).Name) & "|"
                            & Positive'Image (I)));
         end if;
      end loop;
      Text_Sorting.Sort (Names);
      for Key of Names loop
         declare
            S : constant String := -Key;
            I : constant Positive :=
              Positive'Value (S (Index (S, "|") + 1 .. S'Last));
         begin
            Put_Line (F, "<tr><td><code>" & Link (I) & "</code></td><td>"
                      & (-Units (Decls (I).Unit).Name)
                      & (if Length (Decls (I).Owner) > 0
                         then "." & (-Decls (I).Owner) else "")
                      & "</td><td>" & Summary (Decls (I).Doc) & "</td></tr>");
         end;
      end loop;
      Put_Line (F, "</table>");
      Footer (F);
      Close (F);
   end Index_Page;

   procedure Style (Dir : String) is
      F : File_Type;
   begin
      Create (F, Out_File, Dir & "/style.css");
      Put_Line (F, ":root{color-scheme:light dark;--fg:#1d2126;--bg:#fff;"
                & "--soft:#f3f5f7;--line:#d9dee3;--link:#0a58a8;--dim:#667085}");
      Put_Line (F, "@media(prefers-color-scheme:dark){:root{--fg:#e6e8eb;"
                & "--bg:#15181c;--soft:#1e2329;--line:#333a42;--link:#7cb7ff;"
                & "--dim:#9aa4b2}}");
      Put_Line (F, "body{margin:0;background:var(--bg);color:var(--fg);"
                & "font:15px/1.55 system-ui,sans-serif}");
      Put_Line (F, "nav{display:flex;flex-wrap:wrap;gap:16px;padding:10px 24px;"
                & "background:var(--soft);border-bottom:1px solid var(--line)}");
      Put_Line (F, "main{max-width:960px;margin:0 auto;padding:16px 24px 64px}");
      Put_Line (F, "a{color:var(--link);text-decoration:none}"
                & "a:hover{text-decoration:underline}");
      Put_Line (F, "pre{background:var(--soft);padding:10px 12px;"
                & "border-radius:6px;overflow-x:auto;font-size:13px}");
      Put_Line (F, "table{border-collapse:collapse;width:100%}"
                & "th,td{border:1px solid var(--line);padding:5px 9px;"
                & "text-align:left;vertical-align:top}th{background:var(--soft)}");
      Put_Line (F, "h2{margin-top:36px;border-bottom:2px solid var(--line)}"
                & "h4{margin-bottom:4px}.meta,.c{color:var(--dim)}");
      Close (F);
   end Style;

   Undocumented : Natural := 0;
   Sources      : Text_Vectors.Vector;

begin
   if Argument_Count /= 2 then
      Put_Line (Standard_Error, "usage: docgen SOURCE_DIR OUTPUT_DIR");
      Set_Exit_Status (Failure);
      return;
   end if;
   declare
      use Ada.Directories;
      Search : Search_Type;
      Found  : Directory_Entry_Type;
   begin
      Start_Search (Search, Argument (1), "*.ads");
      while More_Entries (Search) loop
         Get_Next_Entry (Search, Found);
         Sources.Append (+Full_Name (Found));
      end loop;
      End_Search (Search);
      Create_Path (Argument (2));
   end;
   Text_Sorting.Sort (Sources);
   for Path of Sources loop
      Parse (-Path);
   end loop;
   Resolve;
   for U in 1 .. Positive (Units.Length) loop
      Unit_Page (Argument (2), U);
   end loop;
   Index_Page (Argument (2));
   Style (Argument (2));

   for D of Decls loop
      if Length (D.Doc) = 0 then
         Put_Line ("undocumented: " & (-Units (D.Unit).Name) & "." & (-D.Name));
         Undocumented := Undocumented + 1;
      end if;
   end loop;
   Put_Line (Natural'Image (Natural (Units.Length)) & " packages,"
             & Natural'Image (Natural (Decls.Length)) & " declarations,"
             & Natural'Image (Undocumented) & " undocumented");
end Docgen;
