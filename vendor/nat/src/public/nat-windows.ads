with NAT.Containers;
with NAT.Application;
package NAT.Windows is
   type Window_Type is new Containers.Container_Type with private;
   procedure Create (Item : in out Window_Type; Parent : in out Application.Application_Type'Class; Text : String; Width, Height : Positive) with Post => Item.Is_Alive;
private
   type Window_Type is new Containers.Container_Type with null record;
end NAT.Windows;
