--  TValidator and its kinds: what may be typed in an input line, and what is
--  accepted when its dialog is closed.
--
--  Give one to Dialogs.SetValidator, which takes its ownership.
with Ada.Containers.Indefinite_Vectors;
with Ada.Strings.Wide_Wide_Unbounded; use Ada.Strings.Wide_Wide_Unbounded;

package Validators is

   --  Base of the validators.
   type TValidator is abstract tagged private;

   --  Reference to a validator of any kind.
   type PValidator is access all TValidator'Class;

   --  True while the text may still become valid; a key that would break it is
   --  refused.
   function IsValidInput (V : TValidator; Text : Wide_Wide_String)
     return Boolean;

   --  True if the finished text is acceptable.
   function IsValid (V : TValidator; Text : Wide_Wide_String)
     return Boolean is abstract;

   --  Shown when the text is not acceptable.
   function ErrorMessage (V : TValidator) return Wide_Wide_String is abstract;

   --  Only the given characters can be typed.
   type TFilterValidator is new TValidator with private;

   --  Refuses characters that are not in the list.
   overriding function IsValidInput (V : TFilterValidator;
                                     Text : Wide_Wide_String) return Boolean;

   --  Same test as IsValidInput.
   overriding function IsValid (V : TFilterValidator; Text : Wide_Wide_String)
     return Boolean;

   --  "Invalid character".
   overriding function ErrorMessage (V : TFilterValidator)
     return Wide_Wide_String;

   --  Accepts the characters of Chars; "a-z" style ranges are not expanded.
   function NewFilterValidator (Chars : Wide_Wide_String) return PValidator;

   --  A whole number between two limits.
   type TRangeValidator is new TValidator with private;

   --  Accepts digits, and a minus sign if the range has negative numbers.
   overriding function IsValidInput (V : TRangeValidator;
                                     Text : Wide_Wide_String) return Boolean;

   --  True for a number inside the range.
   overriding function IsValid (V : TRangeValidator; Text : Wide_Wide_String)
     return Boolean;

   --  Says the range.
   overriding function ErrorMessage (V : TRangeValidator)
     return Wide_Wide_String;

   --  Creates a validator for Low .. High.
   function NewRangeValidator (Low, High : Integer) return PValidator;

   --  Accepts a text found by Lookup.  Extend it to search anywhere.
   type TLookupValidator is abstract new TValidator with private;

   --  True if the text is known.
   function Lookup (V : TLookupValidator; Text : Wide_Wide_String)
     return Boolean is abstract;

   --  Calls Lookup.
   overriding function IsValid (V : TLookupValidator; Text : Wide_Wide_String)
     return Boolean;

   --  "Not in the list".
   overriding function ErrorMessage (V : TLookupValidator)
     return Wide_Wide_String;

   --  A list of accepted texts.
   package Word_Vectors is new Ada.Containers.Indefinite_Vectors
     (Positive, Wide_Wide_String);

   --  Accepts one of a list of texts.
   type TStringLookupValidator is new TLookupValidator with private;

   --  True if the text is in the list, ignoring case.
   overriding function Lookup (V : TStringLookupValidator;
                               Text : Wide_Wide_String) return Boolean;

   --  Creates a validator for the words of the list.
   function NewStringLookupValidator (Words : Word_Vectors.Vector)
     return PValidator;

   --  A picture such as "(##) ####-####": # is a digit, ? a letter, ! a letter
   --  turned to upper case by Fill, @ any character; the others stand for
   --  themselves.
   type TPXPictureValidator is new TValidator with private;

   --  True while the text matches the start of the picture.
   overriding function IsValidInput (V : TPXPictureValidator;
                                     Text : Wide_Wide_String) return Boolean;

   --  True if the text matches the whole picture.
   overriding function IsValid (V : TPXPictureValidator;
                                Text : Wide_Wide_String) return Boolean;

   --  Shows the picture.
   overriding function ErrorMessage (V : TPXPictureValidator)
     return Wide_Wide_String;

   --  Adds the next fixed characters of the picture and applies !.  Returns the
   --  text to show after a character was typed.
   function Fill (V : TValidator'Class; Text : Wide_Wide_String)
     return Wide_Wide_String;

   --  Creates a validator for a picture.
   function NewPXPictureValidator (Picture : Wide_Wide_String)
     return PValidator;

private

   type TValidator is abstract tagged null record;

   type TFilterValidator is new TValidator with record
      Allowed : Unbounded_Wide_Wide_String;
   end record;

   type TRangeValidator is new TValidator with record
      Low, High : Integer := 0;
   end record;

   type TLookupValidator is abstract new TValidator with null record;

   type TStringLookupValidator is new TLookupValidator with record
      Words : Word_Vectors.Vector;
   end record;

   type TPXPictureValidator is new TValidator with record
      Picture : Unbounded_Wide_Wide_String;
   end record;

end Validators;
