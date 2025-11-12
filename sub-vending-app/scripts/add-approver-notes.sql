-- Add approver_notes column to the request table
-- This field allows approvers to add notes to subscription requests

ALTER TABLE [request] ADD approver_notes VARCHAR(MAX) NULL;
GO
