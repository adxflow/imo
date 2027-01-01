with NAT.GUI.Containers;
with NAT.GUI.Application;
package NAT.GUI.Windows is
   type Window_Type is new Containers.Container_Type with private;
   procedure Create (Item : in out Window_Type; Parent : in out Application.Application_Type'Class; Text : String; Width, Height : Positive) with Post => Item.Is_Alive;
   -- Optional redraw batching. Nesting is permitted; pair calls even on error.
   procedure Begin_Update (Item : in out Window_Type);
   procedure End_Update (Item : in out Window_Type);
private
   type Window_Type is new Containers.Container_Type with null record;
end NAT.GUI.Windows;
