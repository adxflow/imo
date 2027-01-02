with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;

package body NAT.GUI.Backend.Web.HTML is
   use Widgets;

   function Escape (Value : String) return String is
      Result : Unbounded_String;
   begin
      for C of Value loop
         case C is
            when '&' => Append (Result, "&amp;");
            when '<' => Append (Result, "&lt;");
            when '>' => Append (Result, "&gt;");
            when '"' => Append (Result, "&quot;");
            when ''' => Append (Result, "&#39;");
            when others => Append (Result, C);
         end case;
      end loop;
      return To_String (Result);
   end Escape;

   function CSS_Color (Color : Color_Type) return String is
     ("rgb(" & Img (Natural (Color.Red)) & "," & Img (Natural (Color.Green))
      & "," & Img (Natural (Color.Blue)) & ")");

   function CSS (State : Native_State; H : Handle_Type) return String is
      N : constant Parent_Data := State.Parents.Element (H);
      Result : Unbounded_String;
      Axis : constant Layout_Type :=
        (if N.Parent = No_Handle then Vertical else State.Parents.Element (N.Parent).Mode);
      Grow : constant Boolean :=
        (if N.Expansion_Set then
            (if Axis = Horizontal then N.Expand_Horizontal else N.Expand_Vertical)
         else N.Kind = Table or else (N.Kind = Panel and then N.Expand));
   begin
      Append (Result, (if Grow then "flex:1 1 0;" else "flex:0 0 auto;"));
      if N.Expansion_Set then
         if Axis = Horizontal then
            Append (Result, (if N.Expand_Vertical then "align-self:stretch;" else "align-self:flex-start;"));
         elsif Axis = Vertical then
            Append (Result, (if N.Expand_Horizontal then "align-self:stretch;" else "align-self:flex-start;"));
         end if;
      end if;
      if N.Kind /= Window then
         if N.Width > 0 then Append (Result, "min-width:" & Img (N.Width) & "px;"); end if;
         if N.Height > 0 then Append (Result, "min-height:" & Img (N.Height) & "px;"); end if;
      end if;
      if N.Kind in Window | Panel | Tab then
         if N.Mode = Grid then
            Append (Result, "display:grid;grid-template-columns:repeat(" & Img (N.Columns) &
              ",minmax(0,1fr));");
         else
            Append (Result, "display:flex;flex-direction:" &
              (if N.Mode = Horizontal then "row;" else "column;"));
         end if;
         Append (Result, "padding:" & Img (N.Padding) & "px;gap:" & Img (N.Spacing) & "px;");
      end if;
      if State.Style_Values.Contains (H) then
         declare
            S : constant Style_Data := State.Style_Values.Element (H);
         begin
            if S.Has_Background then Append (Result, "background:" & CSS_Color (S.Background) & ";"); end if;
            if S.Has_Foreground then Append (Result, "color:" & CSS_Color (S.Foreground) & ";"); end if;
            if S.Font_Size > 0 then Append (Result, "font-size:" & Img (S.Font_Size) & "pt;"); end if;
            if S.Font_Weight = Bold then Append (Result, "font-weight:700;"); end if;
         end;
      end if;
      if N.Kind in Label | Button then
         Append (Result, "text-align:" &
           (case N.Alignment is when Left => "left;", when Center => "center;", when Right => "right;"));
      end if;
      return To_String (Result);
   end CSS;

   function Render
     (State : Native_State; Revision : Natural; Notice : String;
      Stop_Requested : Boolean; Confirmation : Boolean := False;
      Dialog_Title, Dialog_Text : String := "";
      Custom_Dialog : Widgets.Handle_Type := Widgets.No_Handle) return String is
      HTML : Unbounded_String;
      Scope : Handle_Type := No_Handle;
      Modal_Active : constant Boolean := Confirmation or else Custom_Dialog /= No_Handle;
      procedure Add (Text : String) is
      begin
         Append (HTML, Text);
      end Add;

      procedure Node (H : Handle_Type);
      procedure Children (H : Handle_Type) is
      begin
         for C in State.Parents.Iterate loop
            if Parent_Maps.Element (C).Parent = H then Node (Parent_Maps.Key (C)); end if;
         end loop;
      end Children;

      procedure Node (H : Handle_Type) is
         N : constant Parent_Data := State.Parents.Element (H);
         Caption : constant String := Escape (To_String (N.Caption));
         Style : constant String := " style='" & CSS (State, H) & "'";
         Id : constant String := Img (H);
      begin
         if not In_View (State, H, Scope) then return; end if;
         case N.Kind is
            when Application => Children (H);
            when Window | Panel | Tab =>
               Add ("<section class='" & (if N.Kind = Window then "window" else "panel") & "'" & Style & ">");
               Children (H);
               Add ("</section>");
            when Label =>
               Add ("<div class='label'" & Style & ">" &
                 Escape (To_String (State.Text_Values.Element (H))) & "</div>");
            when Button | Menu_Item =>
               Add ("<button type='button'" & Style & " onclick='natSend(" & Id & ",0)'>");
               if Length (N.Icon) /= 0 then
                  Add ("<img alt='' width='20' height='20' style='vertical-align:middle;margin-right:6px' src='data:image/png;base64," &
                    To_String (N.Icon) & "'>");
               end if;
               Add (Caption & "</button>");
            when Text_Entry =>
               Add ("<input type='text' name='v" & Id & "'" & Style & " value='" &
                 Escape (To_String (State.Text_Values.Element (H))) &
                 "' onkeydown=""if(event.key==='Enter'){event.preventDefault();natSend(" & Id & ",0)}"">");
            when Checkbox =>
               Add ("<label" & Style & "><input type='checkbox' name='v" & Id & "' value='1'" &
                 (if State.Checked_Values.Contains (H) then " checked" else "") &
                 " onchange='natSend(" & Id & ",0)'> " & Caption & "</label>");
            when Selector =>
               declare
                  S : constant Selector_Data := State.Selectors.Element (H);
               begin
                  Add ("<select name='v" & Id & "'" & Style &
                    (if S.Items.Is_Empty then " disabled" else "") &
                    " onchange='natSend(" & Id & ",0)'>");
                  if S.Selected = 0 then
                     -- Keep zero submit-able: a disabled selected option
                     -- is omitted from the browser's form data.
                     Add ("<option value='0' selected hidden></option>");
                  end if;
                  for I in S.Items.First_Index .. S.Items.Last_Index loop
                     Add ("<option value='" & Img (I) & "'" &
                       (if I = S.Selected then " selected" else "") & ">" &
                       Escape (To_String (S.Items.Element (I))) & "</option>");
                  end loop;
                  Add ("</select>");
               end;
            when Table =>
               declare
                  T : constant Table_Data := State.Tables_Data.Element (H);
               begin
                  Add ("<div class='table-scroll'" & Style & "><table><thead><tr>");
                  for I in T.Titles.First_Index .. T.Titles.Last_Index loop
                     Add ("<th style='min-width:" & Img (T.Widths.Element (I)) & "px'>");
                     if T.Events.Element (I) /= No_Event then
                        Add ("<button type='button' class='column-head' onclick='natSend(" & Id & ",0," & Img (I) & ")'>" &
                          Escape (To_String (T.Titles.Element (I))) & "</button>");
                     else
                        Add (Escape (To_String (T.Titles.Element (I))));
                     end if;
                     Add ("</th>");
                  end loop;
                  Add ("</tr></thead><tbody>");
                  for I in T.Cells.First_Index .. T.Cells.Last_Index loop
                     Add ("<tr class='" & (if T.Selected = I then "selected" else "") & "'" &
                       (if T.Selected /= I and then T.Cells (I).Has_Background then
                          " style='background-color:" & CSS_Color (T.Cells (I).Background) & "'" else "") &
                       " tabindex='0' onclick='natSend(" & Id & "," & Img (I) & ")'" &
                       " onkeydown=""if(event.key==='Enter'){event.preventDefault();natSend(" & Id & "," & Img (I) & ")}"">");
                     for Value of T.Cells.Element (I).Values loop
                        Add ("<td>" & Escape (To_String (Value)) & "</td>");
                     end loop;
                     Add ("</tr>");
                  end loop;
                  Add ("</tbody></table></div>");
               end;
            when Menu_Bar =>
               Add ("<nav class='menu-bar'>");
               Children (H);
               Add ("</nav>");
            when Menu =>
               Add ("<details><summary>" & Caption & "</summary><div class='menu-items'>");
               Children (H);
               Add ("</div></details>");
            when Tab_Bar =>
               declare
                  T : constant Tab_Data := State.Tabs.Element (H);
               begin
                  Add ("<div" & Style & "><div class='tabs'>");
                  for I in T.Pages.First_Index .. T.Pages.Last_Index loop
                     Add ("<button type='button' onclick='natSend(" & Id & "," & Img (I) & ")' class='" &
                       (if T.Selected = I then "selected" else "") & "'>" &
                       Escape (To_String (State.Parents.Element (T.Pages.Element (I)).Caption)) &
                       "</button>");
                  end loop;
                  Add ("</div>");
                  Children (H);
                  Add ("</div>");
               end;
            when Dialog => null;
         end case;
      end Node;
   begin
      Add ("<!doctype html><html lang='de'><head><meta charset='utf-8'>" &
        "<meta name='viewport' content='width=device-width,initial-scale=1'>" &
        "<title>NAT Web</title><style>" &
        "*{box-sizing:border-box}body{margin:0;background:#eaeff2;color:#223448;font:14px system-ui,sans-serif}" &
        "form{margin:0}.window{min-height:100vh}.panel{min-width:0}.label{white-space:pre-wrap;overflow-wrap:anywhere}" &
        "button,input,select{font:inherit;color:inherit;border:1px solid #b7c1ca;border-radius:4px;padding:7px;background:#fff;min-width:0}" &
        "button,select,summary,tbody tr{cursor:pointer}button:hover,tr:hover{background:#e8f1f8}" &
        ".table-scroll{overflow:auto;min-width:0;min-height:100px;max-height:45vh;background:white}" &
        "table{width:100%;border-collapse:collapse;font-size:13px;text-align:left}" &
        "th,td{padding:7px 10px;border-bottom:1px solid #e6eaed;white-space:nowrap}th{position:sticky;top:0;background:#f1f4f6}" &
        "th .column-head{display:block;width:100%;text-align:left;border:0;background:transparent;padding:0;font:inherit;font-weight:bold}" &
        "th .column-head:hover{color:#295a82}" &
        ".selected{background:#dbeaf8}.menu-bar,.tabs{display:flex;gap:12px;padding:6px;flex-wrap:wrap;background:#f7f9fa}" &
        "details{position:relative}.menu-items{position:absolute;z-index:10;min-width:210px;background:white;padding:6px;box-shadow:0 4px 16px #bcc5cf}" &
        ".menu-items button{display:block;width:100%;text-align:left}.notice{padding:10px;background:#fff0d0}" &
        "body.nat-modal{overflow:hidden}body.nat-modal::before{content:'';position:fixed;inset:0;background:rgba(17,29,44,.42);z-index:1000}" &
        "#nat-confirm,#nat-custom{position:fixed;inset:0;margin:auto;z-index:1001;width:min(440px,calc(100% - 32px));" &
        "max-height:calc(100% - 32px);overflow:auto;padding:24px;color:inherit;background:white;" &
        "border:1px solid #b7c1ca;border-radius:8px;box-shadow:0 12px 48px rgba(17,29,44,.25)}" &
        "#nat-confirm::backdrop,#nat-custom::backdrop{background:transparent}" &
        "#nat-confirm h2,#nat-custom h2{font-size:20px;margin:0 0 16px}" &
        "#nat-custom form{display:flex;flex-direction:column;min-width:0}" &
        "#nat-custom .actions{display:flex;justify-content:flex-end;gap:8px;margin-top:12px}" &
        "#nat-custom .close-dialog{float:right;margin-left:12px}" &
        "#nat-confirm p{white-space:pre-wrap;overflow-wrap:anywhere;line-height:1.5}" &
        "#nat-confirm .actions{display:flex;justify-content:flex-end;flex-wrap:wrap;gap:8px;margin-top:24px}" &
        "#nat-confirm button{padding:9px 16px}#nat-confirm button[value=accept]{background:#295a82;color:white;border-color:#295a82}" &
        "</style><script>let natPending=false;" &
        "function natSend(h,r,c=0){let f=document.getElementById('nat-dialog-form')||document.getElementById('nat');if(natPending||f.hasAttribute('inert'))return;natPending=true;" &
        "f.elements.event_target.value=h;f.elements.event_row.value=r;f.elements.event_column.value=c;f.submit()}" &
        "function natClose(decision){let f=document.getElementById('nat-dialog-form');if(natPending||!f)return;" &
        "natPending=true;f.elements.decision.value=decision;f.action='/dialog-result';f.submit()}" &
        "function natConfirm(){if(natPending)return false;natPending=true;return true}" &
        "window.addEventListener('pageshow',e=>{if(e.persisted)window.location.reload()})" &
        "</script></head><body" & (if Modal_Active then " class='nat-modal'" else "") & ">");
      if not Has_Window (State) or else Stop_Requested then
         Add ("<p class='notice'>NAT Web session ended.</p></body></html>");
         return To_String (HTML);
      end if;
      Add ("<form id='nat' method='post' action='/event' onsubmit='return false'" &
        (if Modal_Active then " inert aria-hidden='true'" else "") & ">" &
        "<input type='hidden' name='revision' value='" & Img (Revision) & "'>" &
        "<input type='hidden' name='event_target' value='0'><input type='hidden' name='event_row' value='0'><input type='hidden' name='event_column' value='0'>");
      if Notice'Length /= 0 and then Custom_Dialog = No_Handle then Add ("<div class='notice'>" & Escape (Notice) & "</div>"); end if;
      for C in State.Parents.Iterate loop
         if Parent_Maps.Element (C).Kind = Application then Node (Parent_Maps.Key (C)); end if;
      end loop;
      Add ("<button type='button' onclick='natSend(0,0)'>NAT Web beenden</button></form>");
      if Confirmation then
         -- Keep the application visible but inert. The dialog owns its own
         -- form; only a decision can resume the suspended callback.
         Add ("<dialog id='nat-confirm' open role='alertdialog' aria-modal='true' " &
           "aria-labelledby='title' aria-describedby='message'>" &
           "<form method='post' action='/confirm' onsubmit='return natConfirm()'>" &
           "<input type='hidden' name='revision' value='" & Img (Revision) & "'>" &
           "<h2 id='title'>" & Escape (Dialog_Title) & "</h2><p id='message'>" & Escape (Dialog_Text) & "</p>" &
           "<div class='actions'><button type='submit' name='decision' value='cancel' autofocus>Abbrechen</button>" &
           "<button type='submit' name='decision' value='accept'>Bestätigen</button></div></form></dialog>" &
           "<script>const modal=document.getElementById('nat-confirm');" &
           "if(typeof modal.showModal==='function'){modal.close();modal.showModal()}" &
           "modal.addEventListener('cancel',e=>{e.preventDefault();modal.querySelector('button[value=cancel]').click()})" &
           "</script>");
      elsif Custom_Dialog /= No_Handle then
         declare
            D : constant Parent_Data := State.Parents.Element (Custom_Dialog);
         begin
            Add ("<dialog id='nat-custom' open aria-modal='true' aria-labelledby='dialog-title' " &
              "style='width:min(" & Img (D.Width) & "px,calc(100% - 32px));min-height:min(" &
              Img (D.Height) & "px,calc(100% - 32px))'>" &
              "<button type='button' class='close-dialog' aria-label='Schließen' onclick=""natClose('cancel')"">&#215;</button>" &
              "<h2 id='dialog-title'>" & Escape (To_String (D.Caption)) & "</h2>" &
              "<form id='nat-dialog-form' method='post' action='/dialog-event' onsubmit='return false'>" &
              "<input type='hidden' name='revision' value='" & Img (Revision) & "'>" &
              "<input type='hidden' name='event_target' value='0'><input type='hidden' name='event_row' value='0'>" &
              "<input type='hidden' name='event_column' value='0'><input type='hidden' name='decision' value=''>");
            if Notice'Length /= 0 then Add ("<div class='notice'>" & Escape (Notice) & "</div>"); end if;
            Scope := Custom_Dialog;
            Children (Custom_Dialog);
            if not D.Responses.Is_Empty then
               Add ("<div class='actions'>");
               for B of D.Responses loop
                  Add ("<button type='button' onclick=""natClose('" &
                    (if B.Result = Accepted then "accept" else "cancel") & "')"">" &
                    Escape (To_String (B.Caption)) & "</button>");
               end loop;
               Add ("</div>");
            end if;
            Add ("</form></dialog><script>const modal=document.getElementById('nat-custom');" &
              "if(typeof modal.showModal==='function'){modal.close();modal.showModal()}" &
              "modal.addEventListener('cancel',e=>{e.preventDefault();natClose('cancel')})</script>");
         end;
      end if;
      Add ("</body></html>");
      return To_String (HTML);
   end Render;

   procedure Check_PNG (Data : Ada.Streams.Stream_Element_Array) is
      use Ada.Streams;
      type U32 is mod 2 ** 32;
      Signature : constant Stream_Element_Array := (137, 80, 78, 71, 13, 10, 26, 10);
      Size : constant Stream_Element_Offset := Data'Length;
      P : Stream_Element_Offset := 8;
      Has_Header, Has_Data : Boolean := False;

      function Byte_At (Offset : Stream_Element_Offset) return U32 is
        (U32 (Data (Data'First + Offset)));

      function Read_U32 (Offset : Stream_Element_Offset) return U32 is
        (Byte_At (Offset) * 16#1000000# + Byte_At (Offset + 1) * 16#10000# +
         Byte_At (Offset + 2) * 256 + Byte_At (Offset + 3));

      procedure Invalid is
      begin
         raise Backend_Error with "Web: invalid PNG icon";
      end Invalid;
   begin
      if Size < 8 or else Data (Data'First .. Data'First + 7) /= Signature then
         Invalid;
      end if;
      while Size - P >= 12 loop
         declare
            Length : constant U32 := Read_U32 (P);
            Code : constant U32 := Read_U32 (P + 4);
            Last : Stream_Element_Offset;
            CRC : U32 := 16#FFFFFFFF#;
         begin
            if Long_Long_Integer (Length) > Long_Long_Integer (Size - P - 12) then Invalid; end if;
            Last := P + 8 + Stream_Element_Offset (Length);
            for I in P + 4 .. Last - 1 loop
               CRC := CRC xor Byte_At (I);
               for Bit in 1 .. 8 loop
                  CRC := (CRC / 2) xor (if (CRC and 1) /= 0 then 16#EDB88320# else 0);
               end loop;
            end loop;
            if (not CRC) /= Read_U32 (Last) then Invalid; end if;
            if not Has_Header then
               if Code /= 16#49484452# or else Length /= 13
                 or else Read_U32 (P + 8) = 0 or else Read_U32 (P + 12) = 0 then
                  Invalid;
               end if;
               Has_Header := True;
            elsif Code = 16#49484452# then
               Invalid; -- duplicate IHDR
            elsif Code = 16#49444154# then
               Has_Data := True;
            elsif Code = 16#49454E44# then
               if Length = 0 and Has_Data and Last + 4 = Size then return; end if;
               Invalid;
            end if;
            P := Last + 4;
         end;
      end loop;
      Invalid;
   end Check_PNG;

   function Base64 (Data : Ada.Streams.Stream_Element_Array) return String is
      Alphabet : constant String := "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/";
      Result : Unbounded_String;
      Acc, Count : Natural := 0;
      procedure Output_Group is
         V : constant Natural := Acc * (256 ** (3 - Count));
      begin
         Append (Result, Alphabet (V / 2 ** 18 + 1));
         Append (Result, Alphabet ((V / 2 ** 12) mod 64 + 1));
         Append (Result, (if Count >= 2 then Alphabet ((V / 64) mod 64 + 1) else '='));
         Append (Result, (if Count = 3 then Alphabet (V mod 64 + 1) else '='));
         Acc := 0;
         Count := 0;
      end Output_Group;
   begin
      for B of Data loop
         Acc := Acc * 256 + Natural (B);
         Count := Count + 1;
         if Count = 3 then Output_Group; end if;
      end loop;
      if Count /= 0 then Output_Group; end if;
      return To_String (Result);
   end Base64;


   function Encode_Icon (Data : Ada.Streams.Stream_Element_Array) return String is
   begin
      if Data'Length /= 0 then Check_PNG (Data); end if;
      return Base64 (Data);
   end Encode_Icon;
end NAT.GUI.Backend.Web.HTML;
