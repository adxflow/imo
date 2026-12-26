-- Shared public-API integration test. The caller supplies only the test hook
-- that queues a click on the single NAT response button.
procedure Test_Dialog_Widgets (Queue_Response : not null access procedure);
