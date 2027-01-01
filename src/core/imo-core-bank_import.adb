with Ada.Calendar;
with Ada.Calendar.Formatting;
with Ada.Exceptions;
with Ada.IO_Exceptions;
with Ada.Streams; use Ada.Streams;
with Ada.Streams.Stream_IO;
with Ada.Strings; use Ada.Strings;
with Ada.Strings.Fixed;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with Ada.Strings.UTF_Encoding;
with Ada.Strings.UTF_Encoding.Wide_Wide_Strings;
with IMO.Model.Types; use IMO.Model.Types;
with IMO.Model.Bank_Accounts; use IMO.Model.Bank_Accounts;
with IMO.Model.Bank_Transactions; use IMO.Model.Bank_Transactions;
with IMO.Core.Bank_Accounts;
with IMO.Core.Bank_Transactions;

package body IMO.Core.Bank_Import is
   subtype Column_Index is Positive range 1 .. 17;
   type Columns_Type is array (Column_Index) of Unbounded_String;
   Header : constant Columns_Type :=
     (To_Unbounded_String ("Auftragskonto"),
      To_Unbounded_String ("Buchungstag"),
      To_Unbounded_String ("Valutadatum"),
      To_Unbounded_String ("Buchungstext"),
      To_Unbounded_String ("Verwendungszweck"),
      To_Unbounded_String ("Glaeubiger ID"),
      To_Unbounded_String ("Mandatsreferenz"),
      To_Unbounded_String ("Kundenreferenz (End-to-End)"),
      To_Unbounded_String ("Sammlerreferenz"),
      To_Unbounded_String ("Lastschrift Ursprungsbetrag"),
      To_Unbounded_String ("Auslagenersatz Ruecklastschrift"),
      To_Unbounded_String ("Beguenstigter/Zahlungspflichtiger"),
      To_Unbounded_String ("Kontonummer/IBAN"),
      To_Unbounded_String ("BIC (SWIFT-Code)"),
      To_Unbounded_String ("Betrag"),
      To_Unbounded_String ("Waehrung"),
      To_Unbounded_String ("Info"));

   function Read_File (Filename : String) return String is
      package IO renames Ada.Streams.Stream_IO;
      use type IO.Count;
      File : IO.File_Type;
   begin
      IO.Open (File, IO.In_File, Filename);
      declare
         Size : constant IO.Count := IO.Size (File);
      begin
         -- Bound memory usage and reject an empty or obviously wrong file.
         if Size = 0 or else Size > 32 * 1024 * 1024 then
            raise Data_Error with "CSV-Datei ist leer oder größer als 32 MiB";
         end if;
         declare
            Bytes : Stream_Element_Array (1 .. Stream_Element_Offset (Size));
            Last : Stream_Element_Offset;
            Result : String (1 .. Integer (Size));
         begin
            IO.Read (File, Bytes, Last);
            IO.Close (File);
            if Last /= Bytes'Last then
               raise Data_Error with "CSV-Datei konnte nicht vollständig gelesen werden";
            end if;
            for I in Bytes'Range loop
               Result (Integer (I)) := Character'Val (Bytes (I));
            end loop;
            return Result;
         end;
      end;
   exception
      when E : Ada.IO_Exceptions.Name_Error | Ada.IO_Exceptions.Use_Error |
               Ada.IO_Exceptions.Device_Error | Ada.IO_Exceptions.End_Error =>
         if IO.Is_Open (File) then IO.Close (File); end if;
         raise Data_Error with "CSV-Datei konnte nicht gelesen werden: " &
           Ada.Exceptions.Exception_Message (E);
      when others =>
         if IO.Is_Open (File) then IO.Close (File); end if;
         raise;
   end Read_File;

   function Decode (Bytes : String) return String is
      package UTF renames Ada.Strings.UTF_Encoding.Wide_Wide_Strings;
      -- Windows-1252 differs from Latin-1 at bytes 80..9F.
      type Codepoints is array (16#80# .. 16#9F#) of Natural;
      CP1252 : constant Codepoints :=
        (16#20AC#, 0, 16#201A#, 16#0192#, 16#201E#, 16#2026#, 16#2020#, 16#2021#,
         16#02C6#, 16#2030#, 16#0160#, 16#2039#, 16#0152#, 0, 16#017D#, 0,
         0, 16#2018#, 16#2019#, 16#201C#, 16#201D#, 16#2022#, 16#2013#, 16#2014#,
         16#02DC#, 16#2122#, 16#0161#, 16#203A#, 16#0153#, 0, 16#017E#, 16#0178#);
      BOM : constant String := Character'Val (16#EF#) & Character'Val (16#BB#) & Character'Val (16#BF#);
      Has_BOM : constant Boolean := Bytes'Length >= 3 and then Bytes (Bytes'First .. Bytes'First + 2) = BOM;
   begin
      -- Strict UTF-8 first, or Sparkasse's usual Windows-1252 export.
      begin
         declare
            Value : constant Wide_Wide_String := UTF.Decode
              (Bytes (Bytes'First + (if Has_BOM then 3 else 0) .. Bytes'Last));
         begin
            return UTF.Encode (Value);
         end;
      exception
         when Ada.Strings.UTF_Encoding.Encoding_Error =>
            if Has_BOM then
               raise Data_Error with "Ungültige UTF-8 CSV-Datei";
            end if;
      end;
      declare
         Value : Wide_Wide_String (1 .. Bytes'Length);
      begin
         for I in Value'Range loop
            declare
               Byte : constant Natural := Character'Pos (Bytes (Bytes'First + I - 1));
               Code : constant Natural := (if Byte in CP1252'Range then CP1252 (Byte) else Byte);
            begin
               if Code = 0 then
                  raise Data_Error with "Ungültiges Zeichen in CSV-Datei";
               end if;
               Value (I) := Wide_Wide_Character'Val (Code);
            end;
         end loop;
         return UTF.Encode (Value);
      end;
   end Decode;

   function Date (Value : String) return Time_Type is
   begin
      if Value'Length /= 8 or else Value (Value'First + 2) /= '.'
        or else Value (Value'First + 5) /= '.'
      then
         raise Data_Error with "Datum muss im Format TT.MM.JJ stehen";
      end if;
      for I in Value'Range loop
         if I /= Value'First + 2 and then I /= Value'First + 5 and then Value (I) not in '0' .. '9' then
            raise Data_Error with "Ungültiges Buchungsdatum";
         end if;
      end loop;
      return Time_Type (Ada.Calendar.Formatting.Time_Of
        (Year => 2000 + Integer'Value (Value (Value'First + 6 .. Value'Last)),
         Month => Integer'Value (Value (Value'First + 3 .. Value'First + 4)),
         Day => Integer'Value (Value (Value'First .. Value'First + 1)),
         Hour => 0, Minute => 0, Second => 0, Time_Zone => 0));
   exception
      when Constraint_Error | Ada.Calendar.Time_Error =>
         raise Data_Error with "Ungültiges Buchungsdatum";
   end Date;

   function Amount (Value : String) return Amount_Type is
      Normal : Unbounded_String;
      Comma : Boolean := False;
      Fraction, Group : Natural := 0;
      Grouped : Boolean := False;
   begin
      if Value'Length = 0 then raise Data_Error with "Betrag fehlt"; end if;
      for I in Value'Range loop
         case Value (I) is
            when '-' | '+' =>
               if I /= Value'First then raise Data_Error with "Ungültiger Betrag"; end if;
               Append (Normal, Value (I));
            when '0' .. '9' =>
               Append (Normal, Value (I));
               if Comma then Fraction := Fraction + 1; else Group := Group + 1; end if;
            when '.' =>
               if Comma or else Group = 0 or else Group > 3 or else (Grouped and then Group /= 3) then
                  raise Data_Error with "Ungültiger Tausendertrenner";
               end if;
               Grouped := True;
               Group := 0;
            when ',' =>
               if Comma or else Group = 0 or else (Grouped and then Group /= 3) then
                  raise Data_Error with "Ungültiger Betrag";
               end if;
               Comma := True;
               Append (Normal, '.');
            when others => raise Data_Error with "Ungültiger Betrag";
         end case;
      end loop;
      if not Comma or else Fraction /= 2 then
         raise Data_Error with "Betrag muss zwei Nachkommastellen haben";
      end if;
      return Amount_Type'Value (To_String (Normal));
   exception
      when Constraint_Error => raise Data_Error with "Betrag außerhalb des gültigen Bereichs";
   end Amount;

   procedure Import_CSV (Filename : String; Booked, Inserted, Duplicates, Pending : out Natural) is
      Content : constant String := Decode (Read_File (Filename));
      Accounts : constant Bank_Account_Vectors.Vector := Bank_Accounts.Get_Bank_Account_List;
      Rows : Bank_Transaction_Vectors.Vector;
      Fields : Columns_Type;
      Field : Unbounded_String;
      Column : Column_Index := Column_Index'First;
      Row_Number : Natural := 0;
      Pending_Count : Natural := 0;
      type Parser_State is (At_Start, Unquoted, Quoted, After_Quote);
      State : Parser_State := At_Start;
      Row_Started : Boolean := False;
      I : Natural := Content'First;

      function Account_For (IBAN : String) return Bank_Account_Record_Type is
         Normal : constant String := Bank_Accounts.Normalize_Account (IBAN);
      begin
         for Account of Accounts loop
            if To_String (Account.IBAN) = Normal then return Account; end if;
         end loop;
         raise Data_Error with "Bankkonto nicht gefunden. Bitte zuerst unter Bankkonten anlegen.";
      end Account_For;

      procedure End_Field is
      begin
         if Column = Column_Index'Last then
            raise Data_Error with "Zu viele CSV-Spalten";
         end if;
         Fields (Column) := Field;
         Column := Column + 1;
         Field := Null_Unbounded_String;
         State := At_Start;
      end End_Field;

      procedure End_Row is
      begin
         if Column /= Column_Index'Last then
            raise Data_Error with "CSV-Zeile hat nicht 17 Spalten";
         end if;
         Fields (Column) := Field;
         if Row_Number = 0 then
            if Fields /= Header then
               raise Data_Error with "Datei entspricht nicht Sparkasse CSV-CAMT V8";
            end if;
         elsif To_String (Fields (17)) = "Umsatz vorgemerkt" then
            Pending_Count := Pending_Count + 1;
         elsif To_String (Fields (17)) = "Umsatz gebucht" then
            if Length (Fields (9)) /= 0 or else Length (Fields (10)) /= 0
              or else Length (Fields (11)) /= 0
            then
               raise Data_Error with "Sammler- oder Rücklastschriftdetails werden noch nicht unterstützt";
            end if;
            declare
               Account : constant Bank_Account_Record_Type := Account_For (To_String (Fields (1)));
               Item : Bank_Transaction_Record_Type :=
                 (Bank_Account_Id => Account.Id,
                  Booking_Date => Date (To_String (Fields (2))),
                  Value_Date => Date (To_String (Fields (3))),
                  Booking_Text => Fields (4),
                  Purpose => Fields (5),
                  Creditor_Id => Fields (6),
                  Mandate_Reference => Fields (7),
                  End_To_End_Reference => Fields (8),
                  Counterparty_Name => Fields (12),
                  Counterparty_IBAN => Fields (13),
                  Counterparty_BIC => Fields (14),
                  Amount => Amount (To_String (Fields (15))),
                  Currency => Fields (16),
                  Booked => True, Id => No_Id);
            begin
               Bank_Transactions.Validate (Item);
               Rows.Append (Item);
            end;
         else
            raise Data_Error with "Unbekannter Buchungsstatus";
         end if;
         Row_Number := Row_Number + 1;
         Fields := (others => Null_Unbounded_String);
         Field := Null_Unbounded_String;
         Column := Column_Index'First;
         State := At_Start;
         Row_Started := False;
      end End_Row;
   begin
      -- Semicolon CSV, including escaped quotes, separators and newlines in
      -- quoted fields. Bare CR, LF and CRLF are accepted as record separators.
      while I <= Content'Last loop
         declare
            Ch : constant Character := Content (I);
         begin
            if Ch = ASCII.NUL then raise Data_Error with "Ungültiges Nullzeichen in CSV"; end if;
            if State = Quoted then
               if Ch = '"' then State := After_Quote; else Append (Field, Ch); end if;
            elsif State = After_Quote and then Ch = '"' then
               Append (Field, '"');
               State := Quoted;
            elsif Ch = ';' then
               End_Field;
               Row_Started := True;
            elsif Ch = ASCII.LF or else Ch = ASCII.CR then
               if Row_Started then End_Row; end if;
               if Ch = ASCII.CR and then I < Content'Last and then Content (I + 1) = ASCII.LF then
                  I := I + 1;
               end if;
            elsif State = After_Quote then
               raise Data_Error with "Zeichen nach schließendem Anführungszeichen";
            elsif Ch = '"' then
               if State /= At_Start then raise Data_Error with "Unerwartetes Anführungszeichen"; end if;
               Row_Started := True;
               State := Quoted;
            else
               Append (Field, Ch);
               State := Unquoted;
               Row_Started := True;
            end if;
         end;
         I := I + 1;
      end loop;
      if State = Quoted then raise Data_Error with "CSV-Anführungszeichen nicht geschlossen"; end if;
      if Row_Started then End_Row; end if;
      if Row_Number = 0 then raise Data_Error with "CSV-Kopfzeile fehlt"; end if;

      Bank_Transactions.Import_Batch (Rows, Inserted, Duplicates);
      Booked := Natural (Rows.Length);
      Pending := Pending_Count;
   exception
      when E : Data_Error =>
         raise Data_Error with "CSV (Datensatz " &
           Ada.Strings.Fixed.Trim (Natural'Image (Row_Number + 1), Both) & "): " &
           Ada.Exceptions.Exception_Message (E);
   end Import_CSV;
end IMO.Core.Bank_Import;
