with Ada.Characters.Conversions; use Ada.Characters.Conversions;
with Ada.Strings.Fixed;
with Ada.Strings.Wide_Wide_Fixed;
with Ada.Wide_Wide_Characters.Handling; use Ada.Wide_Wide_Characters.Handling;

package body Validators is

   function IsValidInput (V : TValidator; Text : Wide_Wide_String)
     return Boolean is
      pragma Unreferenced (V, Text);
   begin
      return True;
   end IsValidInput;

   overriding function IsValidInput (V : TFilterValidator;
                                     Text : Wide_Wide_String) return Boolean is
      Allowed : constant Wide_Wide_String := To_Wide_Wide_String (V.Allowed);
   begin
      return (for all C of Text =>
                Ada.Strings.Wide_Wide_Fixed.Index (Allowed, (1 => C)) > 0);
   end IsValidInput;

   overriding function IsValid (V : TFilterValidator; Text : Wide_Wide_String)
     return Boolean is
   begin
      return V.IsValidInput (Text);
   end IsValid;

   overriding function ErrorMessage (V : TFilterValidator)
     return Wide_Wide_String is
      pragma Unreferenced (V);
   begin
      return "Invalid character";
   end ErrorMessage;

   function NewFilterValidator (Chars : Wide_Wide_String) return PValidator is
   begin
      return new TFilterValidator'
        (TValidator with To_Unbounded_Wide_Wide_String (Chars));
   end NewFilterValidator;

   --  The text as a number; False if it is not one.
   function Number (Text : Wide_Wide_String; N : out Integer) return Boolean is
   begin
      N := 0;
      if Text = "" or else (for some C of Text => C not in '0' .. '9' | '-')
      then
         return False;
      end if;
      N := Integer'Wide_Wide_Value (Text);
      return True;
   exception
      when Constraint_Error => return False;
   end Number;

   overriding function IsValidInput (V : TRangeValidator;
                                     Text : Wide_Wide_String) return Boolean is
      N : Integer;
   begin
      return Text = "" or else (Text = "-" and then V.Low < 0)
        or else (Number (Text, N) and then (N >= 0 or else V.Low < 0));
   end IsValidInput;

   overriding function IsValid (V : TRangeValidator; Text : Wide_Wide_String)
     return Boolean is
      N : Integer;
   begin
      return Number (Text, N) and then N in V.Low .. V.High;
   end IsValid;

   overriding function ErrorMessage (V : TRangeValidator)
     return Wide_Wide_String is
      function Image (N : Integer) return Wide_Wide_String is
        (To_Wide_Wide_String
           (Ada.Strings.Fixed.Trim (Integer'Image (N), Ada.Strings.Both)));
   begin
      return "Enter a number from " & Image (V.Low) & " to " & Image (V.High);
   end ErrorMessage;

   function NewRangeValidator (Low, High : Integer) return PValidator is
   begin
      return new TRangeValidator'(TValidator with Low, High);
   end NewRangeValidator;

   overriding function IsValid (V : TLookupValidator; Text : Wide_Wide_String)
     return Boolean is
   begin
      return TLookupValidator'Class (V).Lookup (Text);
   end IsValid;

   overriding function ErrorMessage (V : TLookupValidator)
     return Wide_Wide_String is
      pragma Unreferenced (V);
   begin
      return "Not in the list";
   end ErrorMessage;

   overriding function Lookup (V : TStringLookupValidator;
                               Text : Wide_Wide_String) return Boolean is
   begin
      return (for some W of V.Words => To_Lower (W) = To_Lower (Text));
   end Lookup;

   function NewStringLookupValidator (Words : Word_Vectors.Vector)
     return PValidator is
   begin
      return new TStringLookupValidator'(TValidator with Words => Words);
   end NewStringLookupValidator;

   function Is_Fixed (C : Wide_Wide_Character) return Boolean is
     (C not in '#' | '?' | '!' | '@');

   function Matches (Mask, C : Wide_Wide_Character) return Boolean is
     (case Mask is
         when '#'       => C in '0' .. '9',
         when '?' | '!' => Is_Letter (C),
         when '@'       => True,
         when others    => C = Mask);

   function Matches_Start (Picture, Text : Wide_Wide_String) return Boolean is
     (Text'Length <= Picture'Length
      and then
        (for all I in 0 .. Text'Length - 1 =>
           Matches (Picture (Picture'First + I), Text (Text'First + I))));

   overriding function IsValidInput (V : TPXPictureValidator;
                                     Text : Wide_Wide_String) return Boolean is
   begin
      return Matches_Start (To_Wide_Wide_String (V.Picture), Text);
   end IsValidInput;

   overriding function IsValid (V : TPXPictureValidator;
                                Text : Wide_Wide_String) return Boolean is
   begin
      return Text'Length = Length (V.Picture) and then V.IsValidInput (Text);
   end IsValid;

   overriding function ErrorMessage (V : TPXPictureValidator)
     return Wide_Wide_String is
   begin
      return "Expected " & To_Wide_Wide_String (V.Picture);
   end ErrorMessage;

   function Fill (V : TValidator'Class; Text : Wide_Wide_String)
     return Wide_Wide_String is
   begin
      if V not in TPXPictureValidator'Class then
         return Text;
      end if;
      declare
         Picture : constant Wide_Wide_String :=
           To_Wide_Wide_String (TPXPictureValidator (V).Picture);
         Result  : Unbounded_Wide_Wide_String;
         P       : Positive := Picture'First;
      begin
         for C of Text loop
            --  the fixed characters the user did not type
            while P <= Picture'Last and then Is_Fixed (Picture (P))
              and then C /= Picture (P)
            loop
               Append (Result, Picture (P));
               P := P + 1;
            end loop;
            if P <= Picture'Last and then Picture (P) = '!' then
               Append (Result, To_Upper (C));
            else
               Append (Result, C);
            end if;
            P := P + 1;
         end loop;
         return To_Wide_Wide_String (Result);
      end;
   end Fill;

   function NewPXPictureValidator (Picture : Wide_Wide_String)
     return PValidator is
   begin
      return new TPXPictureValidator'
        (TValidator with To_Unbounded_Wide_Wide_String (Picture));
   end NewPXPictureValidator;

end Validators;
