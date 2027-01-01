private package NAT.Database.Backend.Native.Executor is
   procedure Run (Tables : in out Table_Vectors.Vector; Cmd : Command_Type;
                  Bindings : Value_Vectors.Vector; Results : out Result_Type);
end NAT.Database.Backend.Native.Executor;
